# How blog-cms Works Together

[CODEBASE_GUIDE.md](CODEBASE_GUIDE.md) explains each file on its own. This file explains how they
**connect**: who calls whom, what data moves between them, and the shared rules that hold
everything together.

> Open in VS Code and press `Ctrl+Shift+V` for the formatted view.

---

## 1. The whole system on one page

```
                         ┌───────────────────────────────────────────────┐
  WHO ASKS               │                DJANGO (your code)             │        OUTSIDE SERVICES
                         │                                               │
  Browser  ──HTML pages─►│  urls.py ─► views.py ─► templates ─► HTML     │
                         │                │                              │
  Postman / app ─JSON──► │  urls.py ─► api/views.py ─► serializers ─► JSON
                         │                │                              │
                         │                └─► rag/answer.ask() ──────────┼──► Voyage AI  (text → numbers)
                         │                       │                       │──► OpenAI     (writes the answer)
  You in /admin/ ──────► │  admin.py ─► rag/indexer.index_post() ────────┼──► Voyage AI
                         │                │                              │
                         │                ▼                              │
                         │        Django ORM (models.py)                 │
                         └────────────────┬──────────────────────────────┘
                                          ▼
                              PostgreSQL on Neon (+ pgvector)
                     tables: Post, Category, Tag, Author, User, Sentence
```

There are **three doors** into the system:

| Door | Who uses it | Speaks | Main files |
|---|---|---|---|
| **Website** | Visitors in a browser | HTML | `blog/urls.py`, `blog/views.py`, `blog/templates/` |
| **API** | Postman, a future React/phone app, `eval_ask.py` | JSON | `blog/api/`, `core/views.register`, simplejwt |
| **Admin** | You (staff) | HTML forms | `blog/admin.py` |

All three doors lead to the **same database**, and that's what connects them. If you publish a post
in the admin, it appears on the website, in the API, and (once indexed) in AI search, because they
all read the same `Post` table.

---

## 2. The layers: each one only talks to the one below it

Think of a building where each floor only uses the stairs to the floor below:

```
  Floor 5  ROUTING        blog-project/urls.py, blog/urls.py, blog/api/urls.py, core/urls.py
              │  "which code handles this address?"
  Floor 4  HTTP / VIEWS   blog/views.py, blog/api/views.py, core/views.py, blog/admin.py
              │  "read the request, check input, choose a status code"
  Floor 3  LOGIC          rag/answer.py, rag/indexer.py, rag/retrieval.py, rag/citations.py,
              │           rag/chunking.py, serializers.py, filters.py
              │  "do the actual work"
  Floor 2  OUTSIDE APIs   rag/embeddings.py (Voyage), answer._call_llm (OpenAI)
              │  "the only places that call the internet"
  Floor 1  DATA           blog/models.py, rag/models.py  →  PostgreSQL
                 "what is stored and how"
```

**Why build it like this?**
- **You can change one floor without breaking the others.** To switch from OpenAI to another AI, you
  edit only `_call_llm`. To switch from Voyage, you edit only `embeddings.py`.
- **You can test one floor at a time.** The tests replace Floor 2 with fakes, so they run Floors 3–5
  for real without paying for API calls.
- **The view stays small.** `ask_ai` is about 20 lines: it checks input and calls `ask()`. It knows
  nothing about vectors.

A good self-check: **HTTP things (`Response`, status codes) belong only on Floor 4.** The two
`return Response(...)` lines currently in `rag/answer.py` and `rag/embeddings.py` break this rule,
which is exactly why they cause bugs (see section 9).

---

## 3. How the database tables connect

```
                 ┌──────────┐
                 │   User   │  (Django built-in: logins, hashed passwords)
                 └────┬─────┘
                      │ one-to-one (optional)
                 ┌────▼─────┐
                 │  Author  │
                 └────┬─────┘
                      │ many posts → one author   (author deleted → post.author = empty)
┌──────────┐     ┌────▼─────┐      many ↔ many      ┌──────┐
│ Category ├─────►   Post   ◄──────────────────────►│ Tag  │
└──────────┘     └────┬─────┘  (hidden link table)   └──────┘
 many posts →         │ one post → many sentences
 one category         │ (post deleted → its sentences deleted: CASCADE)
 (category deleted    ▼
  → post.category  ┌──────────────────────────────────────────────┐
  = empty)         │ Sentence                                     │
                   │  post · para_index · sent_index  ← unique    │
                   │  text · section · is_code                    │
                   │  embedding  (1024 numbers, HNSW index)       │
                   └──────────────────────────────────────────────┘
```

- `blog` owns Post, Category, Tag and Author. `rag` owns Sentence. `rag` **depends on** `blog` (Sentence
  points to Post), but `blog`'s models don't know `rag` exists.
- `Post.status` is the **single switch** for visibility. Every reader checks it:

| Reader | How it hides drafts |
|---|---|
| Website list | `Post.objects.filter(status="published")` in `blog/views.blog_list` |
| Website detail | `.get(slug=slug, status="published")`, so a draft gives 404 |
| API list/detail | `PostViewSet.get_queryset()` filters published, so a draft gives 404 |
| AI search | `retrieval.py` filters `post__status="published"` |
| AI index | Admin `save_model` deletes a draft's sentences |

---

## 4. The life of a post (the WRITE path)

How a post gets from your keyboard into the AI search:

```
 (A) content/posts/*.md ──python manage.py load_posts──┐
 (B) populate_posts.py ──run in the shell──────────────┤──► Post rows in the database
 (C) /admin/ → Add post → Save ────────────────────────┘        │
                                                                 │  only (C) and the admin
                                                                 │  "Reindex" action continue ↓
                                                                 ▼
                                               blog/admin.py  PostAdmin.save_model
                                                                 │
                                    status == "draft"? ── yes ─► indexer.delete_sentences(post)
                                                                 │ no
                                                                 ▼
                                               rag/indexer.index_post(post)
                                                 │
            ┌────────────────────────────────────┼────────────────────────────────────┐
            ▼                                    ▼                                    ▼
  1. rag/chunking.split_post          2. rag/embeddings.embed_post_chunks    3. transaction.atomic:
     markdown → list of chunks           adds "[Article | Section]" labels      delete old Sentences
     {text, para_index, sent_index,      ONE Voyage call → one vector           bulk_create new ones
      section, is_code}                  (1024 numbers) per chunk                (text + vector)
```

**Things that connect here:**
- **Chunking and storage share the "address".** `split_post` produces `para_index` and `sent_index`,
  and `Sentence` stores them with a **unique** rule on (post, para_index, sent_index). Later,
  `retrieval._neighbour_text` and `citations._unique_hits` both rely on that same address.
- **Embedding and storage share the size.** `OUTPUT_DIMENSION = 1024` in `embeddings.py` must equal
  `VectorField(dimensions=1024)` in `rag/models.py`.
- **"Rebuild, don't add."** Every save deletes and recreates a post's sentences inside one
  transaction, so saving twice gives the same result as saving once, and nobody ever sees a
  half-built index.
- ⚠️ **Gap:** paths (A) and (B) create posts but do **not** index them. After loading posts, tick
  them in the admin and run **"Reindex selected posts"**.

---

## 5. The life of a question (the READ path)

```
 POST /api/posts/ask_ai/   {"question": "What is the demo password for the staging box?"}
 Authorization: Bearer eyJ...
        │
        ▼
 ROUTING   blog-project/urls → blog/urls ("api/") → blog/api/urls (router) → PostViewSet.ask_ai
        │
        ▼
 SECURITY  settings.REST_FRAMEWORK → JWTAuthentication reads the token  → who are you?
           @action(permission_classes=[IsAuthenticated])                → are you allowed?
           (no or bad token → 401, nothing else runs, no money spent)
        │
        ▼
 VIEW      ask_ai: is it text? not blank? ≤ 500 chars?  (no → 400)
        │
        ▼
 LOGIC     rag/answer.ask(question)
        │
        ├─► rag/retrieval.retrieve(question, k=8)
        │      ├─► rag/embeddings.embed_query ──► Voyage (input_type="query") ──► 1024 numbers
        │      └─► SQL via the ORM:  published sentences, CosineDistance to the question,
        │                            closest 8, HNSW index (ef_search=400)
        │      returns: [{hit, before, after, section, post_title, post_slug, distance, ...}, ...]
        │
        ├─► Gate 1: best distance > 0.80?  → {"answer": "not found", "sources": []}   (no AI call)
        │
        ├─► rag/citations.build_sources(hits)
        │      sort by distance, remove duplicates by address,
        │      → [{post, section, sentence, link, score = 1 − distance}, ...]
        │
        ├─► build_prompt(question, sources)   rules + question + "[1] … [2] …"
        ├─► _call_llm(prompt) ──► OpenAI ──► "The password is river-stone-19 [1]."
        │
        └─► Gate 2: reply is "not found"?  → no sources
        │
        ▼
 VIEW      Response({"answer": ..., "sources": [...]}, 200)
           (Voyage/OpenAI failed → AskError → Response({"error": ...}, 502))
```

**Things that connect here:**
- **The same model, two sides.** The index was built with `input_type="document"` and the question
  uses `input_type="query"`, both from the same Voyage model. That's why a question lands near its answer.
- **The same distance everywhere.** The HNSW index was built with `vector_cosine_ops`, retrieval sorts
  by `CosineDistance`, gate 1 compares that distance to `MAX_DISTANCE`, and citations turn it into
  `score = 1 − distance`.
- **One numbered list, two uses.** `build_sources` makes one list. `build_prompt` numbers it `[1]`,
  `[2]`…, and the JSON returns the *same* list, so `[1]` in the answer is `sources[0]`.
- **Errors travel up, and each floor does one job.** Floor 2 *raises* the error, `ask()` *logs* it
  and turns it into `AskError`, and the view *picks* the status code (502).

---

## 6. The life of a user (accounts and tokens)

```
 1. POST /api/register/  {username, email, password}
       core/views.register → checks → validate_password (rules from settings)
       → User.objects.create_user (password stored HASHED) → 201 {id, username}

 2. POST /api/token/  {username, password}
       simplejwt TokenObtainPairView → checks the password hash
       → 200 {access (5 min), refresh (1 day)}       wrong password → 401

 3. Any protected request:  header  Authorization: Bearer <access>
       JWTAuthentication checks the signature using SECRET_KEY → request.user = that user

 4. Access expired?  POST /api/token/refresh/ {refresh}  → 200 {new access}
```

**What connects here:**
- **`SECRET_KEY` (from `.env`) signs every token.** If it changes, every existing token stops working.
  If it leaks, anyone can make fake tokens.
- **Two separate login systems:**

| | API | Admin |
|---|---|---|
| How you log in | JWT token in a header | Session cookie (login form) |
| Set up by | `REST_FRAMEWORK` in settings | `SessionMiddleware` + `AuthenticationMiddleware` |
| Who may enter | Any registered user (for `ask_ai`) | Staff/superusers only |

- **What's public and what's protected today:**

| Public | Needs a token |
|---|---|
| Website pages, `GET /api/posts/…`, register, token, refresh | `POST /api/posts/ask_ai/` |
| ⚠️ also `POST/PUT/DELETE` on the posts, categories, tags and authors APIs (not intended) | |

---

## 7. The glue: settings and environment variables

`settings.py` is where everything is plugged together. Each line connects something:

| Setting | What it connects |
|---|---|
| `load_dotenv()` | `.env` → environment, so the Voyage key, OpenAI key, `DATABASE_URL` and `SECRET_KEY` reach the code without being in Git |
| `INSTALLED_APPS` | turns on `blog`, `core`, `rag`, DRF, django-filter and the admin, so Django finds their models, admin and templates |
| `DATABASES` (from `DATABASE_URL`) | Every `Model.objects...` call → PostgreSQL on Neon |
| `ROOT_URLCONF` | Every request → `blog-project/urls.py` |
| `TEMPLATES["APP_DIRS"]` | `render(..., "blog/post_list.html")` → `blog/templates/blog/post_list.html` |
| `REST_FRAMEWORK` | Every API request → JWT check |
| `AUTH_PASSWORD_VALIDATORS` | `register` → password rules |
| `SECRET_KEY` | Signs JWT tokens and admin session cookies |

Secrets that live **only** in environment variables (never in the code):

| Variable | Read by |
|---|---|
| `DATABASE_URL` | `settings.py` |
| `SECRET_KEY`, `DEBUG`, `ALLOWED_HOSTS` | `settings.py` |
| `VOYAGE_API_KEY` | `voyageai.Client()` in `embeddings.py` |
| `OPENAI_API_KEY`, `OPENAI_MODEL` | `OpenAI()` and `MODEL` in `answer.py` |

---

## 8. How the tests fit in

Tests use the **same doors** as real users, but replace the expensive outside services with fakes:

```
  test  ──APIClient──► urls ─► views ─► answer/retrieval/citations ─► models ─► TEMPORARY test database
                                              │
                                              └─► Voyage / OpenAI   ← replaced by mocks (patch)
```

| Test file | Which part of the system it guards |
|---|---|
| `rag/tests/test_chunking.py` | Chunking rules (write path, step 1) |
| `rag/tests/test_ask.py` | The whole read path: validation, gates, sources, 502 errors, 401 |
| `blog/tests/test_auth_visibility.py` | Tokens unlock `ask_ai`, and drafts are hidden on the API and website |
| `core/tests.py` | Register, login, refresh, and a real Bearer token |

**Patch where the name is used:** `answer.py` did `from rag.retrieval import retrieve`, so tests patch
`rag.answer.retrieve`. The view did `from rag.answer import ask`, so tests patch
`blog.api.views.ask`. An import makes a *copy of the name* in the importing file, and the code uses
that copy.

---

## 9. Where the connections are currently loose

These are the places where the parts don't fit together cleanly yet. They're listed with fixes so
you can practise.

| Loose connection | What happens | Fix |
|---|---|---|
| `answer._call_llm` and `embeddings.embed_query` return a `Response` on failure (an HTTP thing on Floors 2–3) | OpenAI down gives a **500**. Voyage down gives a 502 only by luck, and the real error is lost. | Delete those `try/except` blocks and DRF imports, and let the error rise to `ask()`. |
| Post API writes have no permission | Anyone can create or delete posts | `permission_classes = [IsAuthenticatedOrReadOnly]` on the ViewSets |
| `load_posts` and `populate_posts.py` don't index | New posts aren't searchable until reindexed | Run the admin "Reindex" action, or call `index_post` in those scripts |
| `eval_ask.py` sends no token | 401 on every question | Log in first and send `Authorization: Bearer …` |
| The chunker misses a paragraph that follows a heading with no blank line | That paragraph is never searchable, and `section` holds paragraph text | Use only the heading's first line as `section`, and chunk the rest |
| `retrieve` collects `before`/`after`, but the prompt doesn't use them | Sentences like "It keeps latency low" reach the model without context | Optionally add the neighbours to each prompt line |

---

## 10. One sentence that sums it up

**Posts go in through the admin (or scripts), get cut into sentences and turned into numbers by Voyage,
and are stored next to their post. A logged-in user's question is turned into numbers the same way,
matched against those sentences by cosine distance, and sent with the closest ones to OpenAI, which
answers only from them. Everything is plugged together by `urls.py` (which code runs) and
`settings.py` (which database, keys and login rules), and every reader shows only `published` posts.**
