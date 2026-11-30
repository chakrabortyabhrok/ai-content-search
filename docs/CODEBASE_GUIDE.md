# The blog-cms Codebase, Explained From Zero

This guide walks through **every working file** in this project, line by line, in plain English.
It assumes you know nothing. If a word sounds like jargon, it is explained the first time it appears
(and again in the **Word list** in Part 1).

**How to read it:** go top to bottom the first time. Part 1 gives you the words, Part 2 the map,
Parts 3–8 go file by file, Part 9 follows real requests through the whole system, and Part 10 is an
honest list of things that are broken or unused today.

> Tip: open this file in VS Code and press `Ctrl+Shift+V` to see it nicely formatted.

---

## Contents

- [Part 1 — The big picture and the words you need](#part-1--the-big-picture-and-the-words-you-need)
- [Part 2 — The tools (libraries) and the folder map](#part-2--the-tools-libraries-and-the-folder-map)
- [Part 3 — Project-level files](#part-3--project-level-files)
- [Part 4 — The `blog` app](#part-4--the-blog-app)
- [Part 5 — The `core` app](#part-5--the-core-app)
- [Part 6 — The `rag` app (the AI search)](#part-6--the-rag-app-the-ai-search)
- [Part 7 — The tests](#part-7--the-tests)
- [Part 8 — Helper scripts](#part-8--helper-scripts)
- [Part 9 — Five journeys through the whole system](#part-9--five-journeys-through-the-whole-system)
- [Part 10 — Known problems and unused files](#part-10--known-problems-and-unused-files)

---

# Part 1 — The big picture and the words you need

## What does this project do?

It is a **blog website** with two extra powers:

1. An **API** — a way for other programs (a phone app, Postman, a React website) to ask for blog
   posts as data instead of as web pages.
2. An **AI question box** — you ask "What is the demo password for the staging box?" and it finds
   the *exact sentence* in the blog posts that answers it, then asks an AI model to write a short
   answer that points to that sentence.

## A restaurant analogy

| Restaurant | This project |
|---|---|
| A customer walks in and orders | A **browser** or **Postman** sends a **request** |
| The host checks the order and sends it to the right cook | **URLs** (`urls.py`) decide which code handles the request |
| The cook makes the dish | A **view** (a Python function) does the work |
| The pantry with ingredients | The **database** stores posts, users, sentences |
| The plate the dish is served on | A **template** (HTML) or **JSON** (data) |
| The bouncer at the VIP room | **Authentication** (login/tokens) and **permissions** |
| A specialist chef you phone for help | **Voyage AI** (turns text into numbers) and **OpenAI** (writes answers) |

## Word list

| Word | Meaning, simply |
|---|---|
| **Python** | The programming language everything here is written in. |
| **Framework** | A big toolbox that already solves common problems so you don't start from nothing. |
| **Django** | The Python framework this website is built on. It handles URLs, databases, admin, logins, and more. |
| **App** (Django) | One folder of related features. This project has three: `blog`, `core`, `rag`. |
| **Request / Response** | The browser *asks* (request); the server *answers* (response). |
| **URL** | The address you visit, like `/blog/my-post/`. |
| **View** | A Python function (or class) that receives a request and returns a response. |
| **Model** | A Python class that describes a database table. One model = one table. |
| **Database** | Where data is stored permanently. Here: **PostgreSQL** (hosted on **Neon**, a cloud service). |
| **Row / Column** | A database table is like a spreadsheet: each row is one thing (one post), each column one property (its title). |
| **ORM** | "Object-Relational Mapper": Django's way of letting you write `Post.objects.filter(...)` in Python instead of writing SQL. |
| **SQL** | The language databases understand. Django writes it for you. |
| **Query** | A question you ask the database ("give me all published posts"). |
| **QuerySet** | Django's object that represents a query. It is **lazy** — it only runs when you actually use the results. |
| **Migration** | A file that tells the database how to change its tables (add a column, create a table). |
| **Template** | An HTML file with placeholders (`{{ post.title }}`) that Django fills in. |
| **API** | "Application Programming Interface": a way for programs to talk to programs, usually with JSON. |
| **JSON** | A text format for data: `{"title": "Hello", "id": 3}`. |
| **REST API** | A common style of API: URLs are "things" (`/api/posts/`), and the HTTP method says what to do (GET = read, POST = create, PUT = update, DELETE = remove). |
| **HTTP status code** | A number in every response: `200` OK, `201` Created, `400` you sent bad data, `401` not logged in, `403` logged in but not allowed, `404` not found, `405` wrong method, `500` the server crashed, `502` a service we depend on failed. |
| **DRF** | "Django REST Framework": an add-on that makes building APIs in Django much easier. |
| **Serializer** (DRF) | Converts a model object ↔ JSON. |
| **ViewSet** (DRF) | A class that bundles list/create/read/update/delete views for one model. |
| **Router** (DRF) | Automatically creates URLs for a ViewSet. |
| **Authentication** | *Who are you?* (checking a login or token) |
| **Permission** | *Are you allowed?* (after we know who you are) |
| **JWT / token** | "JSON Web Token": a signed string the server gives you after login. You send it back with each request to prove who you are. Like a wristband at a concert. |
| **Access / Refresh token** | Access token = short-lived wristband (5 min). Refresh token = longer-lived voucher (1 day) you trade for a new wristband. |
| **Environment variable** | A setting stored *outside* the code (in the `.env` file), e.g. secret keys. Keeps secrets out of Git. |
| **Embedding / Vector** | A list of numbers (here 1024 of them) that represents the *meaning* of a piece of text. Texts with similar meaning get similar numbers. |
| **Cosine distance** | A way to measure how far apart two vectors point. `0` = same meaning, bigger = less related. |
| **pgvector** | An add-on for PostgreSQL that can store vectors and search them fast. |
| **Index** (database) | A lookup structure that makes searching faster, like the index at the back of a book. |
| **HNSW** | The kind of fast (but *approximate*) vector index used here. |
| **LLM** | "Large Language Model": an AI that writes text, like GPT. |
| **RAG** | "Retrieval-Augmented Generation": first **retrieve** relevant text from your own data, then let an LLM **generate** an answer using only that text. |
| **Chunk** | A small piece of a document. Here: one sentence (or one code block). |
| **Test** | Code that checks other code works. Run with `pytest`. |
| **Mock** | A fake stand-in used in tests so we don't call real paid services. |
| **Decorator** | The `@something` line above a function. It wraps the function to add behaviour. |
| **Class / Object** | A class is a blueprint; an object is one thing built from it. `Post` is a class; "my first post" is an object. |
| **Inherit** | `class PostAdmin(admin.ModelAdmin)` means "PostAdmin is a ModelAdmin, plus my changes". |
| **`self`** | Inside a class's method, `self` means "this particular object". |
| **Import** | `from x import y` = "bring the tool `y` from the file/library `x` so I can use it here". |
| **Docstring** | A `"""triple-quoted"""` description right under a function/class/file. It explains what it is for. |
| **Comment** | A line starting with `#`. Python ignores it; it is for humans. |

---

# Part 2 — The tools (libraries) and the folder map

## The libraries in `requirements.txt` that matter

`requirements.txt` is a shopping list: `pip install -r requirements.txt` installs everything on it.
The `==1.2.3` part pins an exact version so every computer gets the same thing.

| Library | What it does for this project |
|---|---|
| `Django` | The main framework. |
| `djangorestframework` (DRF) | Builds the JSON API (`/api/posts/` etc.). |
| `djangorestframework-simplejwt` | Login tokens (JWT): `/api/token/`. |
| `django-filter` | Lets the API filter posts: `/api/posts/?category=tech`. |
| `psycopg2-binary` | The "driver" that lets Python talk to PostgreSQL. |
| `dj-database-url` | Turns one long database address (`DATABASE_URL`) into Django's database settings. |
| `pgvector` | Python side of pgvector: the `VectorField`, `HnswIndex`, `CosineDistance`. |
| `python-dotenv` | Reads your `.env` file into environment variables. |
| `voyageai` | Talks to Voyage AI to turn text into vectors. |
| `openai` | Talks to OpenAI to generate answers. |
| `gunicorn` | A production web server that runs Django on Render (the hosting site). |
| `requests` | Makes HTTP calls from Python (used by `eval_ask.py`). |

Most other lines in `requirements.txt` (like `anyio`, `httpx`, `pydantic`) are **dependencies of
dependencies** — libraries that the libraries above need. You never import them yourself.

`requirements-dev.txt` adds test tools (`pytest`, `pytest-django`, `pytest-mock`). "dev" means
"only needed while developing", not on the live website.

## Folder map

```
blog-cms/
├── manage.py                ← the command-line remote control for Django
├── blog-project/            ← project-wide settings and the main URL list
│   ├── settings.py
│   ├── urls.py
│   ├── wsgi.py / asgi.py    ← entry points for real web servers
├── blog/                    ← the blog: posts, categories, tags, authors, the API
│   ├── models.py            ← database tables
│   ├── admin.py             ← the /admin/ control panel (+ auto-indexing on save)
│   ├── views.py, urls.py    ← HTML pages
│   ├── api/views.py, api/urls.py ← JSON API (+ the ask_ai endpoint)
│   ├── serializers.py, filters.py
│   ├── templates/blog/      ← HTML templates
│   ├── management/commands/load_posts.py ← `python manage.py load_posts`
│   └── tests/
├── core/                    ← early learning pages + register endpoint + base template
├── rag/                     ← the AI search engine
│   ├── models.py            ← the Sentence table (with vectors)
│   ├── chunking.py          ← post text → sentences
│   ├── embeddings.py        ← sentences → vectors (Voyage AI)
│   ├── indexer.py           ← chunk → embed → store, for one post
│   ├── retrieval.py         ← question → closest sentences
│   ├── citations.py         ← sentences → numbered sources
│   ├── answer.py            ← sources → prompt → OpenAI → answer
│   └── tests/
├── content/posts/*.md       ← 30 blog posts as markdown files
├── populate_posts.py        ← script that loads 25 more posts
├── eval_ask.py              ← script that asks 15 test questions
└── requirements*.txt, pytest.ini, Procfile, .gitignore
```

`pgvector/` at the top is a **git submodule** — a copy of the pgvector project's own source code,
kept for reference. Your code does not run it; you use the `pgvector` library from pip.

---

# Part 3 — Project-level files

## `manage.py` — the remote control

Every `python manage.py something` command (runserver, migrate, shell, createsuperuser) starts here.

```python
#!/usr/bin/env python
```
A "shebang". On Linux/Mac it says "run this file with Python" if you run `./manage.py` directly.

```python
"""Django's command-line utility for administrative tasks."""
```
A docstring describing the file.

```python
import os
import sys
```
- `os` = tools for talking to the operating system (here: environment variables).
- `sys` = tools about the running Python program (here: `sys.argv`, the words you typed).

```python
def main():
    """Run administrative tasks."""
    os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'blog-project.settings')
```
- `def main():` creates a function named `main`.
- `os.environ` is the dictionary of environment variables.
- `.setdefault(name, value)` = "if this variable isn't set yet, set it to this value".
- This tells Django: **"my settings are in `blog-project/settings.py`"**.

```python
    try:
        from django.core.management import execute_from_command_line
    except ImportError as exc:
        raise ImportError("Couldn't import Django. ...") from exc
```
- `try:` / `except` = "try this; if this specific error happens, do that instead".
- If Django isn't installed (or you forgot to activate your virtual environment `env/`), you get a
  friendly message instead of a confusing one. `from exc` keeps the original error attached.

```python
    execute_from_command_line(sys.argv)
```
`sys.argv` is the list of words you typed, e.g. `["manage.py", "runserver"]`. Django reads it and
runs that command.

```python
if __name__ == '__main__':
    main()
```
`__name__` is `"__main__"` only when this file is run directly (not imported). So: "if someone runs
this file, call `main()`".

---

## `blog-project/settings.py` — the control panel for the whole site

```python
import os
import dj_database_url
from pathlib import Path
from dotenv import load_dotenv
```
- `os` → read environment variables.
- `dj_database_url` → turn a database address into settings.
- `Path` → a nicer way to work with file paths.
- `load_dotenv` → read the `.env` file.

```python
load_dotenv()
```
Reads `.env` (your secret file, never committed to Git) and puts each `NAME=value` line into the
environment. After this line, `os.environ.get("VOYAGE_API_KEY")` works.

```python
BASE_DIR = Path(__file__).resolve().parent.parent
```
- `__file__` = the path of this settings file.
- `.resolve()` = make it a full absolute path.
- `.parent.parent` = go up two folders → the `blog-cms/` project folder.
- Used later to say where static files go.

```python
SECRET_KEY = os.environ.get("SECRET_KEY", "django-inscure-key-fix-this-in-production")
```
- Django uses this secret to sign things (like login cookies and JWT tokens). If someone knows it,
  they can fake logins.
- `.get(name, default)` = read the variable; if missing, use the default. The default is only for
  practice — the real one comes from `.env` / Render.

```python
DEBUG = os.environ.get("DEBUG", "False") == "True"
```
- `DEBUG=True` shows detailed error pages (great while developing, dangerous on the live site
  because it reveals code).
- Environment variables are always text, so this compares the text to `"True"` to get a real
  `True`/`False`. If `DEBUG` isn't set, it is off (safe default).

```python
ALLOWED_HOSTS = ["localhost", "127.0.0.1", "[::1]"]
```
The website names Django will answer to. These three all mean "this computer". Requests with any
other `Host` are refused (a security feature).

```python
env_hosts = os.environ.get("ALLOWED_HOSTS", "")
if env_hosts:
    ALLOWED_HOSTS.extend([h.strip() for h in env_hosts.split(",")])
```
- Read extra host names from the environment, like `"mysite.com, www.mysite.com"`.
- `.split(",")` cuts the text at commas → a list. `.strip()` removes spaces. `.extend` adds them all
  to the list.
- `[h.strip() for h in ...]` is a **list comprehension**: a one-line loop that builds a list.

```python
RENDER_EXTERNAL_HOSTNAME = os.environ.get("RENDER_EXTERNAL_HOSTNAME")
if RENDER_EXTERNAL_HOSTNAME:
    ALLOWED_HOSTS.append(RENDER_EXTERNAL_HOSTNAME)
```
Render (the hosting company) sets this variable to your site's address. If it exists, allow it.

```python
INSTALLED_APPS = [
    "django.contrib.admin",        # the /admin/ control panel
    "django.contrib.auth",         # users, passwords, login
    "django.contrib.contenttypes", # bookkeeping of which models exist (admin & auth need it)
    "django.contrib.sessions",     # remembers logged-in browsers (admin uses it)
    "django.contrib.messages",     # the green/yellow banners in admin
    "django.contrib.staticfiles",  # serves CSS/JS/images
    "django.contrib.postgres",     # PostgreSQL-only extras
    "rest_framework",              # DRF, for the API
    "django_filters",              # filtering for the API
    "blog",                        # your apps ↓
    "core",
    "rag",
]
```
The list of apps Django loads. If an app isn't here, Django ignores its models, admin and templates.

```python
REST_FRAMEWORK = {
    'DEFAULT_AUTHENTICATION_CLASSES': [
        'rest_framework_simplejwt.authentication.JWTAuthentication',
    ],
}
```
Tells DRF: **"to find out who is calling the API, look for a JWT token in the `Authorization`
header."** It's the *only* way to log in to the API, which is why a missing token gives **401**.
Note: there is no `DEFAULT_PERMISSION_CLASSES` here, so by default every API endpoint is open to
everyone (`AllowAny`) unless a view says otherwise.

```python
MIDDLEWARE = [ ... ]
```
**Middleware** = checkpoints every request passes through *before* reaching your view, and every
response passes through on the way out. In order:
- `SecurityMiddleware` → adds security headers.
- `SessionMiddleware` → loads the browser's session (needed for admin login).
- `CommonMiddleware` → small fixes, like adding a missing `/` at the end of URLs.
- `CsrfViewMiddleware` → blocks fake form submissions from other websites (CSRF = Cross-Site Request
  Forgery). It's why HTML forms need `{% csrf_token %}`.
- `AuthenticationMiddleware` → sets `request.user` for normal (non-API) pages.
- `MessageMiddleware` → the banner messages.
- `XFrameOptionsMiddleware` → stops other sites from putting your site inside an invisible frame
  (a trick called clickjacking).

```python
ROOT_URLCONF = "blog-project.urls"
```
"The main list of URLs is in `blog-project/urls.py`."

```python
TEMPLATES = [
    {
        "BACKEND": "django.template.backends.django.DjangoTemplates",
        "DIRS": [],
        "APP_DIRS": True,
        "OPTIONS": {
            "context_processors": [
                "django.template.context_processors.request",
                "django.contrib.auth.context_processors.auth",
                "django.contrib.messages.context_processors.messages",
            ],
        },
    },
]
```
- Use Django's own template language.
- `"DIRS": []` → no extra template folders.
- `"APP_DIRS": True` → look for templates inside each app's `templates/` folder. That's how
  `"blog/post_list.html"` is found at `blog/templates/blog/post_list.html`.
- **Context processors** automatically add variables to every template: `request`, `user`, and
  `messages`.

```python
WSGI_APPLICATION = "blog-project.wsgi.application"
```
Where the real web server finds the app (see `wsgi.py` below).

```python
DATABASE_URL = os.environ.get("DATABASE_URL")

if DATABASE_URL:
    DATABASES = {
        "default": dj_database_url.config(
            default="DATABASE_URL",
            conn_max_age=60,
            ssl_require=True
        )
    }
```
- If `.env` has `DATABASE_URL` (yours does — it points to Neon), use it.
- `dj_database_url.config(...)` reads the `DATABASE_URL` variable itself and builds the settings.
- `conn_max_age=60` → reuse a database connection for up to 60 seconds instead of opening a new one
  for every request (faster).
- `ssl_require=True` → the connection must be encrypted (Neon requires this).
- ⚠️ `default="DATABASE_URL"` is the *text* "DATABASE_URL", not the variable. It's never used
  because this branch only runs when the variable exists, so it's harmless but confusing.

```python
else:
    DATABASES = {
        "default": {
            "ENGINE": "django.db.backends.postgresql",
            "NAME": os.getenv("DB_NAME", "blog_db"),
            "USER": os.getenv("DB_USER", "blog_user"),
            "PASSWORD": os.getenv("DB_PASSWORD"),
            "HOST": os.getenv("DB_HOST", "localhost"),
            "PORT": os.getenv("DB_PORT", "5432"),
        }
    }
```
Otherwise, connect to a PostgreSQL on your own computer using separate settings. `os.getenv` is the
same as `os.environ.get`.

```python
import sys
if 'test' in sys.argv:
    DATABASES = {
        'default': {
            'ENGINE': 'django.db.backends.sqlite3',
            'NAME': ':memory:',
        }
    }
```
- If you typed `python manage.py test`, switch to SQLite (a tiny database) kept in memory.
- ⚠️ This **breaks** `python manage.py test`: SQLite can't create the pgvector HNSW index, so it
  crashes with `near "WITH": syntax error`. Use **`pytest`** instead — it doesn't trigger this
  (its command doesn't contain the word `test` on its own) and uses a temporary PostgreSQL database.

```python
AUTH_PASSWORD_VALIDATORS = [
    {"NAME": "...UserAttributeSimilarityValidator"},  # not too similar to username/email
    {"NAME": "...MinimumLengthValidator"},            # at least 8 characters
    {"NAME": "...CommonPasswordValidator"},           # not a famous password like "password123"
    {"NAME": "...NumericPasswordValidator"},          # not only digits
]
```
Rules a new password must pass. `register` uses them via `validate_password`.

```python
LANGUAGE_CODE = "en-us"   # English
TIME_ZONE = "UTC"         # store times in world time
USE_I18N = True           # translation system on
USE_TZ = True             # dates remember their time zone
```

```python
STATIC_URL = "static/"
STATIC_ROOT = BASE_DIR / "staticfiles"
```
- Static files (CSS, JS, images) are served at `/static/...`.
- `python manage.py collectstatic` copies them all into the `staticfiles/` folder for the live site.
  `BASE_DIR / "staticfiles"` joins paths (the `/` works on `Path` objects).

---

## `blog-project/urls.py` — the front door

Lines 1–11 are **commented out** (start with `#`). They are an older version kept for reference;
Python ignores them.

```python
from django.contrib import admin
from django.urls import path, include
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView
from core.views import register
```
- `admin` → the admin site.
- `path` → one URL rule. `include` → "use another file's URL list here".
- The two token views come ready-made from simplejwt.
- `register` → your sign-up view.

```python
urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/register/', register, name='register'),
    path('api/token/', TokenObtainPairView.as_view(), name='token_obtain_pair'),
    path('api/token/refresh/', TokenRefreshView.as_view(), name='token_refresh'),
    path('', include('blog.urls')),
    path('', include('core.urls')),
]
```
- Django checks this list **top to bottom** and uses the **first** match.
- `/admin/...` → the admin.
- `/api/register/` → sign up. `/api/token/` → log in (get tokens). `/api/token/refresh/` → new access token.
- `.as_view()` turns a **class-based view** into something `path` can use.
- `name='...'` gives the URL a nickname so code can build it with `reverse('register')`.
- `''` + `include('blog.urls')` → everything else is handed to the blog's URL list, then core's.

---

## `blog-project/wsgi.py` and `asgi.py` — plugs for real servers

```python
import os
from django.core.wsgi import get_wsgi_application
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'blog-project.settings')
application = get_wsgi_application()
```
- `runserver` is only for development. On the live site, **gunicorn** runs Django. It needs one
  object to call for each request: `application`.
- **WSGI** is the standard "plug shape" between Python web servers and frameworks. **ASGI**
  (`asgi.py`) is the newer plug shape that also supports live connections (WebSockets). You only use
  WSGI today.

## `Procfile` — instructions for Render

```
web: gunicorn blog-project.wsgi:application
```
"To start the website, run gunicorn and give it the `application` object from `blog-project/wsgi.py`."

## `.gitignore` — files Git must never save

- `.env` — your secrets (API keys, database password). Never upload these.
- `env/`, `venv/`, `.venv/` — the virtual environment (installed libraries; huge, rebuildable).
- `__pycache__/`, `*.pyc` — Python's auto-generated speed-up files.
- `db.sqlite3` — a local database file.
- `chunking_explaination.txt` — your notes.

> Note: `__pycache__` files show up in `git status` as modified, which means some were committed
> *before* this rule was added. Git keeps tracking files it already knows about.

## `pytest.ini` — settings for the test runner

```ini
[pytest]
DJANGO_SETTINGS_MODULE = blog-project.settings
python_files = test_*.py tests.py
```
- `pytest-django` reads the first line and loads your Django settings before tests.
- `python_files` = which files count as test files.

## `.vscode/settings.json`

Tells the VS Code Python extension which environment manager to use. Editor-only; Django never reads it.

---

# Part 4 — The `blog` app

## `blog/__init__.py`, `blog/migrations/__init__.py`, etc. (empty files)

An empty `__init__.py` tells Python "this folder is a **package**", so you can write
`from blog.models import Post`.

## `blog/apps.py`

```python
from django.apps import AppConfig

class BlogConfig(AppConfig):
    name = "blog"
```
Django's ID card for the app. `name` is the app's Python path. (Same idea in `core/apps.py` and `rag/apps.py`.)

## `blog/models.py` — the database tables

```python
from django.db import models
from django.utils.text import slugify
from django.contrib.auth.models import User
```
- `models` → the toolbox for defining tables and columns.
- `slugify` → turns `"Hello World!"` into `"hello-world"` (a **slug**: a URL-friendly name).
- `User` → Django's built-in user table.

### `Category`
```python
class Category(models.Model):
    name = models.CharField(max_length=100)
    slug = models.SlugField(max_length=100, unique=True)
```
- `class Category(models.Model)` → a table called `blog_category`.
- `CharField(max_length=100)` → a short text column, at most 100 characters.
- `SlugField` → text that only allows letters, numbers, `-` and `_`. `unique=True` → no two
  categories can share a slug (the database enforces it).
- Django adds an `id` column (1, 2, 3, …) automatically to every model.

```python
    def __str__(self):
        return self.name
```
How the object shows up as text (in admin, in the shell). Without it you'd see `Category object (3)`.

```python
    class Meta:
        verbose_name = "Category"
        verbose_name_plural = "Categories"
        ordering = ["name"]
```
- `Meta` = settings about the table, not columns.
- `verbose_name_plural` fixes the admin's spelling (it would otherwise say "Categorys").
- `ordering` → sorted A→Z by name by default.

### `Author`
```python
class Author(models.Model):
    name = models.CharField(max_length=100, null=False, blank=False)
    # slug = models.SlugField(max_length=100, unique=True)
    email = models.EmailField(null=True, blank=True)
    bio = models.TextField(max_length=500, null=True, blank=True)
```
- `null=True` → the **database** allows "empty". `blank=True` → **forms** (like admin) allow leaving it empty.
- `EmailField` → text that must look like an email.
- `TextField` → long text. (`max_length` on a TextField only limits forms, not the database.)
- The `# slug` line is commented out — ignored.

```python
    user = models.OneToOneField(
        User, on_delete=models.CASCADE, related_name="author", null=True, blank=True
    )
```
- **OneToOneField** → each Author can be linked to at most one User and vice versa.
- `on_delete=models.CASCADE` → if that user is deleted, delete the author too.
- `related_name="author"` → from a user you can write `user.author`.
- Optional (`null=True`), so authors can exist without a login account.

### `Tag`
```python
class Tag(models.Model):
    name = models.CharField(max_length=100)
    slug = models.SlugField(max_length=100, unique=True, blank=True)

    def save(self, *args, **kwargs):
        if not self.slug:
            self.slug = slugify(self.name)
        super().save(*args, **kwargs)
```
- `save` is the method Django calls to store an object. Here we **override** it: before saving, if
  there is no slug, make one from the name.
- `*args, **kwargs` = "accept any extra arguments and pass them along". `super().save(...)` then runs
  Django's normal save.

### `Post`
```python
class Post(models.Model):
    title = models.CharField(max_length=200, help_text="Blog post title")
    slug = models.SlugField(max_length=200, unique=True)
    excerpt = models.TextField(blank=True)
    content = models.TextField()
```
- `help_text` → a hint shown under the field in admin.
- `excerpt` = short summary (optional). `content` = the full post in markdown (required).

```python
    category = models.ForeignKey(
        Category,
        on_delete=models.SET_NULL,
        related_name="posts",
        null=True,
        blank=False,
    )
```
- **ForeignKey** → a column storing the `id` of a row in another table. Many posts → one category.
- `on_delete=models.SET_NULL` → if the category is deleted, keep the post but set its category to empty.
- `related_name="posts"` → `category.posts.all()` lists a category's posts.
- `null=True` but `blank=False` → the database allows empty, but the admin form **requires** you to pick one.

```python
    published_date = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
```
- `auto_now_add` → filled in once, when created. `auto_now` → updated on every save.

```python
    author = models.ForeignKey(Author, on_delete=models.SET_NULL, null=True, blank=True)
```
Optional author.

```python
    STATUS_CHOICES = [
        ("draft", "Draft"),
        ("published", "Published"),
    ]
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default="draft")
```
- Each pair is `(stored value, label shown to humans)`. The database stores `"draft"` or `"published"`.
- `choices` makes admin show a dropdown. New posts start as `"draft"`.
- **This one field decides visibility everywhere**: API, HTML pages and AI search all show only `"published"`.

```python
    tags = models.ManyToManyField(Tag, blank=True, related_name="posts")
```
**ManyToMany** → a post can have many tags, a tag can be on many posts. Django creates a hidden
in-between table to remember the pairs.

```python
    def __str__(self):
        return self.title

    class Meta:
        ordering = ["-published_date"]
```
`-` means **newest first**.

## `blog/admin.py` — the control panel at `/admin/`

```python
from django.contrib import admin, messages
from django.db.models import Count
from .models import Post, Category, Tag, Author
from rag.indexer import delete_sentences, index_post
from rag.models import Sentence
```
- `admin` → the admin toolbox. `messages` → message levels (like WARNING).
- `Count` → lets the database count related rows.
- `.models` → the `.` means "from this same app".
- `index_post` / `delete_sentences` → the AI index helpers. `Sentence` → the AI table.

### `SentenceAdmin` — look, don't touch
```python
@admin.register(Sentence)
class SentenceAdmin(admin.ModelAdmin):
```
`@admin.register(Sentence)` is a decorator: "show the Sentence table in the admin, using these settings".

```python
    list_display = ["post", "para_index", "sent_index", "section", "is_code", "has_embedding"]
    list_filter = ["post", "is_code", "section"]
    search_fields = ["text", "section"]
    ordering = ["post__title", "para_index", "sent_index"]
```
- `list_display` → columns shown in the list page.
- `list_filter` → filter boxes on the right side.
- `search_fields` → what the search box searches.
- `ordering` → `post__title` uses `__` to reach *through* the post link to its title.

```python
    exclude = ["embedding"]
```
Hide the vector (1024 numbers) on the detail page — it's unreadable.

```python
    @admin.display(boolean=True, description="embedded?")
    def has_embedding(self, obj):
        return obj.embedding is not None
```
A made-up column: ✓ if the sentence has a vector, ✗ if not. `boolean=True` shows icons instead of
True/False.

```python
    def has_add_permission(self, request):
        return False
    def has_change_permission(self, request, obj=None):
        return False
    def has_delete_permission(self, request, obj=None):
        return False
```
Nobody can add, edit, or delete sentences by hand — only the indexer writes them. This keeps the
search index trustworthy.

### The "Reindex" button
```python
@admin.action(description="Reindex selected posts (RAG)")
def reindex_posts(modeladmin, request, queryset):
    posts = sentences = 0
    for post in queryset:
        sentences += index_post(post)
        posts += 1
    modeladmin.message_user(request, f"Reindexed {posts} posts ({sentences} sentences).")
```
- An **admin action** appears in the "Action" dropdown on the post list.
- `queryset` = the posts you ticked. For each: rebuild its sentences, add up the counts.
- `posts = sentences = 0` sets both to 0. `+=` means "add to".
- `f"..."` is an **f-string**: `{posts}` is replaced with the value.
- ⚠️ It reindexes **drafts too** if you tick them (but drafts are never *searched*, see `retrieval.py`).

### `CategoryAdmin`
```python
@admin.register(Category)
class CategoryAdmin(admin.ModelAdmin):
    list_display = ["name", "slug"]
    search_fields = ["name"]
    prepopulated_fields = {"slug": ("name",)}
```
`prepopulated_fields` → as you type the name, JavaScript fills in the slug for you.

### `PostAdmin`
```python
@admin.register(Post)
class PostAdmin(admin.ModelAdmin):
    list_display = ["title", "category", "published_date", "author", "status"]
    search_fields = ["title", "excerpt", "content", "status", "author__name", "category__name", "tags__name"]
    list_filter = ["category", "published_date", "status", "author", "tags"]
    prepopulated_fields = {"slug": ("title",)}
    filter_horizontal = ("tags",)
    actions = [reindex_posts]
```
- `filter_horizontal` → a nicer two-box picker for tags.
- `actions` → adds the Reindex action.

```python
    fieldsets = [
        ("Basic Information", {"fields": ("title", "slug", "category", "author")}),
        ("Content", {"fields": ("excerpt", "content")}),
        ("Publishing", {"fields": ("published_date",), "classes": ("collapse",)}),
        ("Status", {"fields": ("status",), "classes": ("collapse",)}),
        ("Tags", {"fields": ("tags",)}),
    ]
```
Groups the edit form into sections. `"collapse"` hides a section until you click "Show".
⚠️ Status is collapsed and defaults to Draft — easy to forget to publish.

```python
    def save_model(self, request, obj, form, change):
        """Save the post, then keep its sentences in sync. Runs once per save."""
        super().save_model(request, obj, form, change)
```
- Django admin calls `save_model` when you click **Save**. `obj` = the post, `change` = True when editing.
- `super().save_model(...)` → do the normal save first.

```python
        if obj.status != "published":
            deleted = delete_sentences(obj)
            self.message_user(request, f"Draft: removed {deleted} sentences from search.")
            return
```
`!=` means "is not equal to". A draft → remove its sentences → show a green banner → `return`
(stop here).

```python
        try:
            count = index_post(obj)
        except Exception as error:
            self.message_user(
                request,
                f"Post saved, but indexing failed: {error}. "
                "Try 'Reindex selected posts' from the post list.",
                level=messages.WARNING,
            )
            return

        self.message_user(request, f"Indexed {count} sentences for search.")
```
- Published → rebuild its sentences (this calls Voyage AI).
- If Voyage fails (e.g. rate limit), don't crash: the post is already saved; show a **yellow** warning.
- Otherwise show "Indexed N sentences".

```python
    def get_deleted_objects(self, objs, request):
        deleted, counts, perms_needed, protected = super().get_deleted_objects(objs, request)
        perms_needed.discard(Sentence._meta.verbose_name)
        return deleted, counts, perms_needed, protected
```
- Before deleting, admin checks you may delete everything that would be deleted with the post (its
  sentences). Because `SentenceAdmin` says "no delete permission", admin refused to delete posts at
  all (403).
- This asks the normal method for its four answers, then removes `"sentence"` from the "missing
  permissions" set. Sentences are removed automatically with their post (CASCADE), so that's safe.
- `a, b, c, d = something()` is **unpacking**: a function returning four things, each stored in its own variable.

### `TagAdmin`
```python
@admin.register(Tag)
class TagAdmin(admin.ModelAdmin):
    search_fields = ["name", "slug"]
    prepopulated_fields = {"slug": ("name",)}
    ordering = ["name"]

    def get_queryset(self, request):
        queryset = super().get_queryset(request)
        return queryset.annotate(post_count=Count("posts"))
```
- `get_queryset` = which rows the admin list shows. Here: all tags, plus a computed `post_count`
  (how many posts use each tag). `annotate` adds a computed column; the database does the counting.

```python
    @admin.display(ordering="post_count", description="Total Posts")
    def get_post_count(self, obj):
        return obj.post_count

    list_display = ["name", "slug", "get_post_count"]
```
Shows that count as a sortable column called "Total Posts".

### `AuthorAdmin`
```python
@admin.register(Author)
class AuthorAdmin(admin.ModelAdmin):
    list_display = ["name", "email", "bio"]
    search_fields = ["name"]
```

## `blog/serializers.py` — model ↔ JSON translators (for the API)

```python
from .models import Post, Category, Tag, Author
from rest_framework import serializers
```

```python
class PostSerializer(serializers.ModelSerializer):
    category = serializers.PrimaryKeyRelatedField(
        queryset=Category.objects.all(), required=False, allow_null=True
    )
    author = serializers.PrimaryKeyRelatedField(
        queryset=Author.objects.all(), required=False, allow_null=True
    )
    tags = serializers.PrimaryKeyRelatedField(
        queryset=Tag.objects.all(), many=True, required=False
    )
```
- `ModelSerializer` → builds itself from a model automatically.
- `PrimaryKeyRelatedField` → when **writing** (creating a post), you send the related thing's `id`
  (e.g. `"category": 3`). `queryset` = the allowed choices. `many=True` → a list of ids for tags.

```python
    class Meta:
        model = Post
        fields = ["title", "slug", "excerpt", "content", "category",
                  "published_date", "author", "tags", "status"]
```
Which columns appear in the JSON.

```python
    def to_representation(self, instance):
        rep = super().to_representation(instance)
        rep["category"] = instance.category.name if instance.category else None
        rep["author"] = instance.author.name if instance.author else None
        rep["tags"] = [tag.name for tag in instance.tags.all()]
        return rep
```
- `to_representation` = "how to turn one post into JSON when **reading**".
- First build the normal JSON, then replace ids with human-friendly names.
- `X if condition else Y` → a one-line if/else. Without the check, a post with no category would crash.

```python
class CategorySerializer(serializers.ModelSerializer):
    class Meta:
        model = Category
        fields = ["name", "slug"]
```
Same idea for Category, Tag (`name`, `slug`) and Author (`name` only — email and bio stay private).

## `blog/filters.py` — `?category=...` filtering for the API

```python
import django_filters
from .models import Post

class CategoryFilterSet(django_filters.FilterSet):
    category = django_filters.CharFilter(field_name="category__slug", lookup_expr="icontains")
    tag = django_filters.CharFilter(field_name="tags__slug", lookup_expr="icontains")
    author = django_filters.CharFilter(field_name="author__name", lookup_expr="icontains")
```
- A **FilterSet** defines URL options for filtering.
- `/api/posts/?category=digital` → posts whose category slug **contains** "digital".
  `icontains` = "contains, ignoring capitals".
- `?tag=...` → by tag slug. `?author=...` → by author name.

```python
    class Meta:
        model = Post
        fields = ["category", "tags", "author"]
```
Also auto-creates exact filters for these fields (e.g. `?tags=5` by tag id).

## `blog/api/urls.py` — the API's URL list (made by a router)

```python
from .views import PostViewSet, CategoryViewSet, TagViewSet, AuthorViewSet
from rest_framework.routers import DefaultRouter

router = DefaultRouter()
router.register(r'posts', PostViewSet, basename='post')
router.register(r'categories', CategoryViewSet, basename='category')
router.register(r'tags', TagViewSet, basename='tags')
router.register(r'authors', AuthorViewSet, basename='author')

urlpatterns = router.urls
```
- The router creates URLs for you. For `posts` it makes:
  - `posts/` → list (GET) and create (POST)
  - `posts/<slug>/` → read (GET), update (PUT/PATCH), delete (DELETE)
  - `posts/ask_ai/` → your extra `@action`
- `r'posts'` → `r` means "raw string" (backslashes are kept as-is; harmless here).
- `basename` → prefix for URL names (`post-list`, `post-detail`, `post-ask-ai`).
- `DefaultRouter` also adds a page at `/api/` listing all endpoints.
- These all live under `/api/` because `blog/urls.py` includes this file at `api/`.

## `blog/api/views.py` — the API's logic

```python
import django_filters
```
Not used in this file (harmless leftover).

```python
from blog.models import Post, Category, Tag, Author
from blog.serializers import PostSerializer, CategorySerializer, TagSerializer, AuthorSerializer
from rest_framework.pagination import PageNumberPagination
from rest_framework.viewsets import ModelViewSet
from django_filters.rest_framework import DjangoFilterBackend
from rest_framework.filters import SearchFilter
from ..filters import CategoryFilterSet
from rest_framework import status
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rag.answer import AskError, ask
```
- `..filters` → `..` means "one folder up" (`blog/filters.py`).
- `status` → named HTTP codes (`status.HTTP_400_BAD_REQUEST` = 400).
- `action` → decorator for extra endpoints. `IsAuthenticated` → "must be logged in".
- `Response` → DRF's response; give it a dict and it becomes JSON.
- `ask` → the whole AI pipeline in one function. `AskError` → its "a service failed" error.

```python
MAX_QUESTION_LENGTH = 500
```
A **constant** (CAPITALS by convention). Questions longer than this are refused — protects your API bill.

```python
class StandardPagnition(PageNumberPagination):
    page_size = 5
    page_size_query_param = "page_size"
    max_page_size = 10
```
**Pagination** = splitting long lists into pages. 5 posts per page; clients may ask
`?page_size=10` but never more than 10. Go to page 2 with `?page=2`. (The class name has a typo,
"Pagnition" — it still works.) The JSON looks like
`{"count": 51, "next": "...?page=2", "previous": null, "results": [...]}`.

```python
class PostViewSet(ModelViewSet):
    serializer_class = PostSerializer
    pagination_class = StandardPagnition
    filter_backends = [DjangoFilterBackend, SearchFilter]
    search_fields = ["title", "excerpt", "content", "author__name"]
    filterset_class = CategoryFilterSet
    lookup_field = "slug"
```
- `ModelViewSet` → list, create, retrieve, update, delete — all ready-made.
- `filter_backends` → turn on filtering (`?category=`) and searching (`?search=django`).
- `lookup_field = "slug"` → detail URLs use the slug: `/api/posts/my-post/` instead of `/api/posts/7/`.

```python
    def get_queryset(self):
        # (three commented-out lines: an idea to show drafts to staff)
        return (
            Post.objects.filter(status="published")
            .select_related('category', 'author')
            .prefetch_related('tags')
        )
```
- `get_queryset` = which posts this API can see. **Only published** → drafts are invisible, and a
  draft's URL gives **404** (DRF searches for the slug *inside* this list).
- `select_related` → fetch category and author **in the same query** (a SQL JOIN), so the
  serializer doesn't run one extra query per post.
- `prefetch_related` → fetch all tags in **one** extra query (ManyToMany can't be JOINed the same way).
- The brackets `( ... )` just let the chain span several lines.

```python
    @action(
        detail=False,
        methods=["post"],
        url_path="ask_ai",
        permission_classes=[IsAuthenticated],
    )
    def ask_ai(self, request):
```
- `@action` adds an extra endpoint to the ViewSet: `/api/posts/ask_ai/`.
- `detail=False` → on the list (`/posts/ask_ai/`), not on one post (`/posts/<slug>/ask_ai/`).
- `methods=["post"]` → only POST. GET gives **405**.
- `permission_classes=[IsAuthenticated]` → **only for this endpoint**: must send a valid token,
  otherwise **401**. The rest of `PostViewSet` stays public.

```python
        question = request.data.get("question")
```
`request.data` = the JSON body, like a dictionary. `.get("question")` → the value, or `None` if missing.

```python
        if not isinstance(question, str) or not question.strip():
            return Response(
                {"error": "Field 'question' is required and must be non-empty text."},
                status=status.HTTP_400_BAD_REQUEST,
            )
```
- `isinstance(question, str)` → "is it text?". `.strip()` removes spaces; `"   "` becomes `""`.
- `not ""` is True. So: missing, not text, or blank → **400**.
- Order matters: if it's a number like `123`, `isinstance` fails first and `.strip()` is never
  called (calling `.strip()` on a number would crash). This is called **short-circuiting** — `or`
  stops as soon as one side is True.

```python
        question = question.strip()
        if len(question) > MAX_QUESTION_LENGTH:
            return Response(
                {"error": f"Question too long (max {MAX_QUESTION_LENGTH} characters)."},
                status=status.HTTP_400_BAD_REQUEST,
            )
```
`len()` = length. Too long → 400.

```python
        try:
            result = ask(question)
        except AskError as exc:
            return Response({"error": str(exc)}, status=status.HTTP_502_BAD_GATEWAY)

        return Response(result)
```
- Run the AI pipeline. If Voyage/OpenAI failed, `ask` raises `AskError` → reply **502** with a
  safe message (`str(exc)` turns the error into its message text).
- Otherwise reply **200** with `{"answer": ..., "sources": [...]}`.

```python
class CategoryViewSet(ModelViewSet):
    queryset = Category.objects.all()
    serializer_class = CategorySerializer
    filter_backends = [DjangoFilterBackend, SearchFilter]
    search_fields = ["name"]
    filterset_fields = ["name"]
    lookup_field = "slug"
```
- Same ready-made API for categories. `queryset` = all categories. `filterset_fields` = quick exact
  filters (`?name=Investments`). Tags are the same. Authors use `lookup_field = "name"`
  (`/api/authors/Priya Patel/`).
- ⚠️ These ViewSets (and `PostViewSet`'s create/update/delete) have **no permission class**, so
  **anyone** can create/edit/delete through the API. See Part 10.

## `blog/urls.py` — the blog's URL list

```python
from django.urls import path, include
from . import views

app_name = "blog"
```
`app_name` → a **namespace**: URL names become `blog:home`, `blog:post_detail`, etc.

```python
urlpatterns = [
    path("", views.home_page, name="home"),
    path("about/", views.about_page, name="about"),
    path("blog/", views.blog_list, name="blog_list"),
    path("blog/<slug:slug>/", views.post_detail, name="post_detail"),
    path("contact/", views.contact_page, name="contact_page"),
    path("api/", include("blog.api.urls")),
]
```
- `""` → the home page `/`.
- `<slug:slug>` → a **path converter**: captures a slug-shaped piece of the URL and passes it to the
  view as `slug=`.
- `api/` → hand the rest to the API router.

## `blog/views.py` — the HTML pages

```python
from django.conf import settings
```
Not used (leftover).

```python
from django.http import HttpResponse
from django.shortcuts import render, get_object_or_404
from core.forms import ContactForm
from .models import Post, Category
```
- `HttpResponse` → send back raw text/HTML.
- `render` → fill a template and send it back.
- `get_object_or_404` → "get this row, or show a 404 page if it doesn't exist".

```python
def home_page(request):
    return render(request, "blog/home.html")

def about_page(request):
    return render(request, "blog/about.html")
```
Every view takes `request` (all info about the visit). These just show a template.

```python
def blog_list(request):
    categories = Category.objects.all()
    category_slug = request.GET.get("category")
```
- All categories (for the filter buttons).
- `request.GET` = the `?key=value` part of the URL. `/blog/?category=investments` → `"investments"`.

```python
    posts = Post.objects.filter(status="published").order_by("-published_date")
    current_category = None
```
Published posts, newest first. `None` = "nothing" in Python.

```python
    if category_slug:
        current_category = get_object_or_404(Category, slug=category_slug)
        posts = posts.filter(category=current_category)
```
If a category was chosen: find it (or 404 if the slug is wrong) and narrow the posts.

```python
    return render(request, "blog/post_list.html", {
        "posts": posts, "categories": categories, "current_category": current_category,
    })
```
The dictionary is the **context**: names the template can use (`{{ posts }}`).

```python
def post_detail(request, slug):
    try:
        post = Post.objects.get(slug=slug, status="published")
        return render(request, "blog/post_detail.html", {"post": post})
    except Post.DoesNotExist:
        return HttpResponse("404 - Post not found", status=404)
```
- `.get(...)` → exactly one row, or raises `DoesNotExist`.
- The status check is **inside** the lookup, so a draft is "not found" → 404 (not 403, which would
  admit the draft exists).

```python
def contact_page(request):
    if request.method == "POST":
        form = ContactForm(request.POST)
        if form.is_valid():
            print("✅ Form submitted successfully!")
            print(form.cleaned_data)
            return render(request, "blog/contact_success.html", {"form": form})
    else:
        form = ContactForm()
    return render(request, "blog/contact.html", {"form": form})
```
- `request.method` → `"GET"` when you open the page, `"POST"` when you submit the form.
- POST: fill the form with the submitted data (`request.POST`). `is_valid()` runs all the field rules.
  If OK → print the data to the terminal (it isn't saved or emailed anywhere) and show "thank you".
- If invalid → fall through to the last line and re-show the form **with error messages**.
- GET: show an empty form.

## `blog/pagination.py` — ⚠️ unused

It contains another `blog_list` function that splits posts into pages of 5 using Django's
`Paginator`. **No URL points to it**, so it never runs. (It also doesn't filter out drafts.) The
working `blog_list` is the one in `views.py`. Line by line, for learning:
- `Paginator(posts, 5)` → split into pages of 5.
- `request.GET.get("page")` → which page number was asked for.
- `paginator.get_page(page_number)` → that page (or the first/last if the number is invalid).
- `categories.filter(slug=...).first()` → the first match or `None`.

## `blog/management/commands/load_posts.py` — `python manage.py load_posts`

Django runs any file in `<app>/management/commands/` as a command named after the file.

```python
import re
from pathlib import Path
from django.core.management.base import BaseCommand
from django.utils.text import slugify
from blog.models import Post, Category
```
`re` = regular expressions (text patterns). `BaseCommand` = the parent class every command uses.

```python
class Command(BaseCommand):
    help = "Load markdown posts from content/posts/ into the database"

    def handle(self, *args, **options):
```
The class **must** be named `Command`; Django calls `handle` when you run it. `help` shows in
`python manage.py help load_posts`.

```python
        folder = Path("content/posts")
        if not folder.exists():
            self.stdout.write(self.style.ERROR(f"Folder not found: {folder}"))
            return
        files = list(folder.glob("*.md"))
        if not files:
            self.stdout.write(self.style.WARNING("No .md files found"))
            return
```
- `glob("*.md")` → every file ending in `.md`. `self.stdout.write` → print. `self.style.ERROR` → in red.

```python
        created = 0
        updated = 0
        for path in sorted(files):
            text = path.read_text(encoding="utf-8")
```
Go through files alphabetically; read each as text (`utf-8` handles special characters like `’`).

```python
            match = re.match(r"^---\s*\n(.*?)\n---\s*\n(.*)$", text, re.DOTALL)
            if not match:
                self.stdout.write(self.style.WARNING(f"Skipped (no front matter): {path.name}"))
                continue
```
Each markdown file begins with **front matter** between two `---` lines:
```
---
title: PostgreSQL pgvector Performance with Django
category: Performance
---
# The post body...
```
The pattern captures two groups: `(.*?)` = the part between the `---` lines, `(.*)` = everything
after. `re.DOTALL` lets `.` match line breaks too. `continue` = skip to the next file.

```python
            front, body = match.groups()
            meta = {}
            for line in front.splitlines():
                if ":" in line:
                    key, value = line.split(":", 1)
                    meta[key.strip()] = value.strip()
```
Turn `title: Hello` lines into a dictionary `{"title": "Hello"}`. `split(":", 1)` splits only at the
**first** colon, so titles containing colons survive.

```python
            title = meta.get("title")
            category_name = meta.get("category", "Uncategorized")
            if not title:
                self.stdout.write(self.style.WARNING(f"Skipped (no title): {path.name}"))
                continue
            slug = slugify(title)
```

```python
            category, _ = Category.objects.get_or_create(
                name=category_name,
                defaults={"slug": slugify(category_name)},
            )
```
`get_or_create` → find a category with this name, or create it. Returns `(object, was_it_created)`;
`_` means "I don't need that second value". `defaults` are only used when creating.

```python
            post, was_created = Post.objects.update_or_create(
                slug=slug,
                defaults={"title": title, "category": category,
                          "content": body.strip(), "status": "published"},
            )
```
`update_or_create` → if a post with this slug exists, **update** it; else **create** it. That makes
the command safe to run many times (no duplicates).

```python
            if was_created:
                created += 1
                self.stdout.write(f"Created: {title}")
            else:
                updated += 1
                self.stdout.write(f"Updated: {title}")
        self.stdout.write(self.style.SUCCESS(f"Done. Created: {created}, Updated: {updated}"))
```
Count and report. Note: this command does **not** index posts for AI search — use the admin
"Reindex selected posts" action afterwards.

## The blog templates (`blog/templates/blog/*.html`)

Templates are HTML with two kinds of special tags:
- `{{ something }}` → **print** a value. `{{ post.title }}` prints the title.
- `{% something %}` → **logic**: `{% if %}`, `{% for %}`, `{% url %}`, `{% block %}`.
- `|` applies a **filter**: `{{ post.published_date|date:"M d, Y" }}` → "Mar 11, 2026";
  `{{ post.content|linebreaks }}` turns line breaks into paragraphs.

The long `class="..."` strings are **Tailwind CSS** classes — each is one tiny style rule
(`rounded-2xl` = rounded corners, `bg-slate-900` = dark background, `hover:-translate-y-1` = lift on
hover, `md:grid-cols-2` = two columns on medium screens). They only control looks, not behaviour.

| Template | What its logic does |
|---|---|
| `home.html`, `about.html` | `{% extends "core/base.html" %}` = "use the base layout", then fill `{% block content %}` with a heading and text. |
| `post_list.html` | Shows category buttons with `{% for category in categories %}`; each links to `{% url 'blog:blog_list' %}?category={{ category.slug }}`. Highlights the active one with `{% if current_category and current_category.slug == category.slug %}`. Then `{% if posts %}` → `{% for post in posts %}` prints a card per post (date, `#{{ forloop.counter }}` number, title, excerpt, author) with a link `{% url 'blog:post_detail' post.slug %}`. `{% else %}` shows "no posts" text. |
| `post_detail.html` | Prints one post: title, date, author, and `{{ post.content|linebreaks }}`. A "Copy Link" button runs a small JavaScript function `copyPostLink()` that copies the page address (`navigator.clipboard.writeText(window.location.href)`), shows "Copied!", then switches back after 1.8 seconds (`setTimeout`). |
| `contact.html` | `<form method="post">` + `{% csrf_token %}` (the anti-forgery hidden field) + `{{ form.as_p }}` (Django prints every form field wrapped in `<p>` tags) + a submit button. |
| `contact_success.html` | "Thank you" text and a link back to the form. |

`{% url 'blog:post_detail' post.slug %}` builds the link from the URL's **name**, so if you ever
change the URL pattern, every link updates automatically.

---

# Part 5 — The `core` app

`core` was your first learning app (URL routing, templates, forms). Today it also holds the
**register** endpoint and the **base layout** template every page uses.

## `core/models.py`, `core/admin.py`
Empty / default. `core` has no database tables.

## `core/forms.py` — the contact form's rules

```python
from django import forms

class ContactForm(forms.Form):
```
A `forms.Form` describes fields and their rules. Django checks them for you (`is_valid()`) and can
print the HTML (`{{ form.as_p }}`).

```python
    name = forms.CharField(
        max_length=80,
        min_length=3,
        widget=forms.TextInput(attrs={'class': 'form-control', 'placeholder': 'Your full name'}),
        error_messages={
            'required': 'Name is required.',
            'min_length': 'Name must be at least 3 characters long'
        }
    )
```
- 3–80 characters.
- `widget` = which HTML input to draw; `attrs` = extra HTML attributes (a CSS class and grey hint text).
- `error_messages` = your own wording for each failed rule.

`email` → `EmailField` (must look like an email). `subject` → 5–20 characters. `message` →
a big `Textarea`, at least 5 characters (the error text says 20 — a small mismatch).

## `core/views.py`

```python
from django.contrib.auth import get_user_model
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError
from django.http import HttpResponse
from django.shortcuts import render
from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from .forms import ContactForm

User = get_user_model()
```
- `get_user_model()` → the project's User class (Django's built-in one here). Using this instead of
  importing `User` directly keeps working if you ever swap in a custom user model.
- `validate_password` → runs the `AUTH_PASSWORD_VALIDATORS` from settings.
- `api_view` / `permission_classes` → decorators that turn a normal function into a DRF API view.
- `AllowAny` → "anyone may call this" (needed: you can't be logged in before you sign up!).
- `status` is imported but not used in this file.

### Practice pages
```python
def home_page(request):
    return render(request, "core/home.html")
def about_page(request):
    return render(request, "core/about.html")
def hello_world(request):
    return HttpResponse("<h1>Hello World from Django!</h1>")
def greet_user(request, name):
    return HttpResponse(f"<h1>Hello, {name.capitalize()}!<h1>")
def post_detail(request, post_id):
    return HttpResponse(f"<h1>Post Detail - ID: {post_id}<h1>")
def blog_post(request, slug):
    return HttpResponse(f"<h1>Blog Post - Slug: {slug}<h1>")
def test_routing(request):
    return HttpResponse(f"<h1>URL Routing is working perfectly!<h1>")
def services_page(request):
    return HttpResponse("<h1>Our Services</h1><ul><li>Web Development</li><li>AI Integration</li></ul>")
def dynamic_year(request, year):
    return HttpResponse(f"<h1>Year: {year}</h1><p>This is a dynamic page for {year}</p>")
```
Early exercises showing that values in the URL (`name`, `post_id`, `slug`, `year`) arrive as
function arguments. `.capitalize()` → first letter uppercase. (Several end with `<h1>` instead of
`</h1>` — browsers forgive it.)

### `register` — sign up
```python
@api_view(["POST"])
@permission_classes([AllowAny])
def register(request):
```
- `@api_view(["POST"])` → a DRF API view that only accepts POST (gives you `request.data`, JSON
  responses, 405 for other methods).
- `@permission_classes([AllowAny])` → open to everyone.

```python
    username = request.data.get("username", "").strip()
    email = request.data.get("email", "").strip()
    password = request.data.get("password", "")
```
Read the three fields; default to `""` if missing; remove spaces around username and email.
⚠️ If someone sends `"username": null` or a number, `.strip()` crashes (500), because the `""`
default only applies when the key is *missing*.

```python
    if not username or not password:
        return Response({"error": "username and password required"}, status=400)
    if User.objects.filter(username=username).exists():
        return Response({"error": "username taken"}, status=400)
```
`.exists()` → a quick yes/no query: "is there at least one user with this name?"

```python
    try:
        validate_password(password)
    except ValidationError as e:
        return Response({"error": e.messages}, status=400)
```
Too short / too common / all numbers → 400 with a list of reasons (`e.messages`).

```python
    user = User.objects.create_user(username=username, email=email, password=password)
    return Response({"id": user.id, "username": user.username}, status=201)
```
- `create_user` **hashes** the password (scrambles it one-way) before saving — the real password is
  never stored. That's why you must use `create_user`, not `create`.
- **201 Created** with the new id and username.

`contact_page` is the same as the blog one, using `core/` templates.

## `core/urls.py`
```python
app_name = 'core'
urlpatterns = [
    path('hello/', views.hello_world, name='hello_world'),
    path('greet/<str:name>/', views.greet_user, name='greet_user'),
    path('post/<int:post_id>/', views.post_detail, name='post_detail'),
    path('blog/<slug:slug>/', views.blog_post, name='blog_post'),
    path('test/', views.test_routing, name='test_routing'),
    path('about/', views.about_page, name='about_page'),
    path('contact/', views.contact_page, name='contact_page'),
    path('services/', views.services_page, name='services_page'),
    path('year/<int:year>/', views.dynamic_year, name='dynamic_year'),
    path('home/', views.home_page, name='home_page'),
]
```
- Converters: `<str:...>` any text, `<int:...>` whole numbers only, `<slug:...>` slug text.
- Because `blog.urls` is included **before** `core.urls`, the blog wins for `about/`, `contact/` and
  `blog/<slug>/` — those three core routes are never reached. The others (`/hello/`, `/year/2026/`,
  …) are live.

## `core/templates/core/base.html` — the layout every page shares

The "picture frame" all pages sit in: `<head>`, navigation bar, footer.
- `<script src="https://cdn.tailwindcss.com">` → loads **Tailwind CSS** from the internet (a CDN =
  Content Delivery Network). The `tailwind.config = {...}` script adds custom `brand` colours.
- The Font Awesome `<link>` → loads icon fonts (`fa-bars` ☰, `fa-xmark` ✕).
- `{% block title %}...{% endblock %}` and `{% block content %}...{% endblock %}` → **holes** that
  child templates fill using `{% extends "core/base.html" %}`.
- `{% url 'blog:home' %}`, `'blog:about'`, `'blog:blog_list'`, `'blog:contact_page'` → nav links.
- `{% now "Y" %}` → the current year in the footer.
- `toggleMobileMenu()` (JavaScript) → on phones, the ☰ button shows/hides the menu by adding or
  removing the `hidden` class, swaps the icon, and updates `aria-expanded` (tells screen readers
  whether the menu is open).
- `{% block extra_js %}{% endblock %}` → a hole for page-specific scripts (post_detail's copy button).

The other `core/templates/core/*.html` files work like the blog ones.

## `core/static/core/css/style.css` — ⚠️ unused
A plain CSS file from your static-files lesson. No template loads it any more (Tailwind replaced it).

---

# Part 6 — The `rag` app (the AI search)

RAG has two halves:

```
WRITE side (when a post is saved):   post text → chunking → embeddings → Sentence rows
READ side  (when someone asks):      question → embedding → closest sentences → prompt → OpenAI → answer
```

## `rag/models.py` — the `Sentence` table

```python
from django.db import models
from blog.models import Post
from pgvector.django import VectorField, HnswIndex
```

```python
class Sentence(models.Model):
    post = models.ForeignKey(Post, on_delete=models.CASCADE, related_name="sentences")
```
Every sentence belongs to one post. Delete the post → its sentences go too (CASCADE).
`post.sentences.all()` lists them.

```python
    para_index = models.IntegerField()
    sent_index = models.IntegerField()
```
The sentence's **address**: which paragraph (counting from 0) and which sentence inside it.

```python
    text = models.TextField()                                # the sentence itself
    section = models.CharField(max_length=200, blank=True)   # the heading above it
    is_code = models.BooleanField(default=False)             # True if it's a code block
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    embedding = VectorField(dimensions=1024, null=True, blank=True)
```
`VectorField(dimensions=1024)` stores a list of exactly 1024 numbers — the sentence's meaning.
It must match the size Voyage returns (`OUTPUT_DIMENSION` in `embeddings.py`).

```python
    class Meta:
        constraints = [
            models.UniqueConstraint(fields=["post", "para_index", "sent_index"],
                                    name="uniq_sentence_address")
        ]
```
The database refuses two rows with the same post + paragraph + sentence. One address = one sentence.

```python
        indexes = [
            HnswIndex(
                name="sentence_embedding_hnsw",
                fields=["embedding"],
                m=16,
                ef_construction=64,
                opclasses=["vector_cosine_ops"],
            )
        ]
```
- A fast search structure for vectors. Think of a map where every point is linked to its nearest
  neighbours; a search hops along links instead of checking every point.
- `m=16` → links per point. `ef_construction=64` → how carefully the map is built.
- `vector_cosine_ops` → built for **cosine distance**, so searches must use `CosineDistance`.

```python
        ordering = ["para_index", "sent_index"]

    def __str__(self):
        return f"{self.post.title}: p{self.para_index}-s{self.sent_index}"
```
Default order = reading order. Shown as e.g. `My Post: p2-s1`.

## `rag/migrations/0001_initial.py` and `0002_...py`

Generated by `python manage.py makemigrations`. `0001` creates the `Sentence` table.
`0002` runs `VectorExtension()` (= SQL `CREATE EXTENSION vector`, switching pgvector on inside
PostgreSQL), adds the `embedding` column, and builds the HNSW index. `python manage.py migrate`
applies them in order.

## `rag/chunking.py` — post text → list of chunks

```python
import re
```
Regular expressions — patterns for finding text.

```python
ABBREVIATIONS = {"e.g", "i.e", "etc", "vs", "dr", "mr", "mrs", "no", "fig", "rs", "approx", "st", "jr"}
```
A **set** (curly braces, no duplicates, very fast to check) of words that end with a dot but don't
end a sentence ("Dr. Rao", "e.g. this").

```python
CODE_FENCE = re.compile(r"```.*?```", re.DOTALL)
```
Finds a code block from ```` ``` ```` to the next ```` ``` ````. `.*?` = "as little as possible", so
two code blocks aren't swallowed as one. `re.compile` prepares the pattern once.

```python
PARA_SPLIT = re.compile(r"\n\s*\n")
```
A blank line (newline, optional spaces, newline) = the gap between paragraphs.

```python
HEADING = re.compile(r"^#{1,6}\s+.+")
```
A markdown heading: 1–6 `#`, a space, then text (`## Install`).

```python
SENT_SPLIT = re.compile(r'(?<=[.!?…])["\')\]]?\s+(?=["\'(\[]?[A-Z0-9])')
```
Where to cut between sentences: right after `.`, `!`, `?` or `…` (maybe followed by a closing quote or
bracket), at the spaces, but only if the next sentence starts with a **capital letter or digit**.
`(?<=...)` = "look behind" and `(?=...)` = "look ahead" — they check without cutting those characters off.

```python
MIN_WORDS = 4
```
Pieces with fewer than 4 words get glued to the previous sentence.

### `split_sentences(paragraph)`
```python
    fragments = [p.strip() for p in SENT_SPLIT.split(paragraph) if p.strip()]
```
Cut the paragraph at every sentence boundary, trim spaces, drop empty pieces.

```python
    merged_fragments = []
    for fragment in fragments:
        if merged_fragments:
            last_fragment = merged_fragments[-1]
            trailing_match = re.findall(r"[\w.]+$", last_fragment)
            if trailing_match:
                last_word = trailing_match[0].rstrip(".").lower()
                if last_word in ABBREVIATIONS:
                    merged_fragments[-1] += " " + fragment
                    continue
        merged_fragments.append(fragment)
```
- `[-1]` = the last item.
- `[\w.]+$` finds the last word (with its dots), e.g. `"Dr."`. `.rstrip(".")` removes trailing dots,
  `.lower()` makes it lowercase → `"dr"`.
- If that's an abbreviation, the cut was wrong → glue this piece back on, and `continue` to the next.

```python
    final_sentences = []
    for fragment in merged_fragments:
        word_count = len(fragment.split())
        if final_sentences and word_count < MIN_WORDS:
            final_sentences[-1] += " " + fragment
        else:
            final_sentences.append(fragment)
    return final_sentences
```
`fragment.split()` splits on spaces → a list of words; `len` = word count. Tiny pieces like "Yes."
join the previous sentence.

### `split_post(content)`
```python
    chunks = []
    code_blocks = []

    def stash(match):
        code_blocks.append(match.group(0))
        return f"CODEBLOCK_{len(code_blocks) - 1}"

    content = CODE_FENCE.sub(stash, content)
```
- Before anything else, hide code blocks so periods inside code (`os.path.join`) never cause cuts.
- `.sub(stash, content)` finds every code block, calls `stash` with it, and replaces the block with
  whatever `stash` returns: `CODEBLOCK_0`, `CODEBLOCK_1`… The real code is saved in `code_blocks`.
- `stash` is a function inside a function; it can still use `code_blocks` (this is called a **closure**).

```python
    section = ""
    para_index = 0
    for para in PARA_SPLIT.split(content):
        para = para.strip()
        if not para:
            continue
```
Walk through the post paragraph by paragraph, skipping empty ones. `section` remembers the latest heading.

```python
        if HEADING.match(para):
            section = para.lstrip("#").strip()
            para_index += 1
            continue
```
A heading isn't stored as a chunk; it becomes the `section` label for what follows.
⚠️ **Known bug:** if the heading is followed by text on the very next line (no blank line), the
whole block — heading *and* paragraph — becomes `section`, and that paragraph is never indexed.

```python
        if re.fullmatch(r"CODEBLOCK_\d+", para):
            idx = int(para.split("_")[1])
            chunks.append({"text": code_blocks[idx], "para_index": para_index,
                           "sent_index": 0, "section": section, "is_code": True})
            para_index += 1
            continue
```
A paragraph that is *only* a placeholder → put the real code back as **one whole chunk**.
`"CODEBLOCK_3".split("_")[1]` → `"3"` → `int` → `3`.

```python
        for sent_index, sentence in enumerate(split_sentences(para)):
            chunks.append({"text": sentence, "para_index": para_index,
                           "sent_index": sent_index, "section": section, "is_code": False})
        para_index += 1
    return chunks
```
A normal paragraph → split into sentences. `enumerate` gives `(0, first), (1, second), …` — free
`sent_index` numbers.

## `rag/embeddings.py` — the only file that talks to Voyage AI

```python
import time
import voyageai
from rest_framework import status
from rest_framework.response import Response

vo = voyageai.Client()
```
- `time` → for waiting between retries.
- `voyageai.Client()` → the Voyage connection. It reads `VOYAGE_API_KEY` from the environment.
  This runs once, when the file is first imported, and is shared.
- ⚠️ The two `rest_framework` imports don't belong here (see `embed_query` below).

```python
MODEL = "voyage-context-4"
OUTPUT_DIMENSION = 1024
MAX_RETRIES = 3
RETRY_WAIT_SECONDS = 2
```
Settings in one place. 1024 must match `VectorField(dimensions=1024)`.

```python
def _with_context(chunk: dict, post_title: str) -> str:
    context = f"Article: {post_title}"
    if chunk["section"]:
        context += f" | Section: {chunk['section']}"
    return f"[{context}]\n{chunk['text']}"
```
- The `_` at the start of the name means "private helper, used only in this file".
- `chunk: dict` and `-> str` are **type hints**: they document "takes a dict, returns text". Python
  doesn't enforce them.
- Builds the text Voyage sees, e.g.
  `[Article: Backups for Docker Postgres | Section: A minimal dump script]` + new line + the sentence.
  "It keeps latency low" means nothing alone; the label tells the model what "it" is.
  Only Voyage sees this label — the database stores the clean sentence.

```python
def embed_post_chunks(chunks: list[dict], post_title: str) -> list[list[float]]:
    if not chunks:
        return []
    inputs = [[_with_context(c, post_title) for c in chunks]]
```
- Empty post → nothing to do, no API call.
- **Double brackets**: a list of documents, each a list of chunks. Here: one document with all its
  chunks, so Voyage embeds each chunk knowing the rest of the post.

```python
    for attempt in range(1, MAX_RETRIES + 1):
        try:
            result = vo.contextualized_embed(
                model=MODEL, inputs=inputs,
                input_type="document", output_dimension=OUTPUT_DIMENSION,
            )
            return result.results[0].embeddings
        except Exception:
            if attempt == MAX_RETRIES:
                raise
            time.sleep(RETRY_WAIT_SECONDS * (2 ** (attempt - 1)))
```
- `range(1, 4)` → attempts 1, 2, 3.
- Try the API. Success → return the list of vectors for the first (only) document.
- Failure → if it was the last attempt, `raise` passes the error on. Otherwise wait
  `2 × 2^(attempt-1)` seconds — 2 s, then 4 s — and try again. Waiting longer each time is called
  **exponential backoff**.
- `input_type="document"` → "this is content to be searched".

```python
def embed_query(question: str) -> list[float]:
    try:
        result = vo.contextualized_embed(
            model=MODEL, inputs=[question],
            input_type="query", output_dimension=OUTPUT_DIMENSION,
        )
        return result.results[0].embeddings[0]
    except Exception as e:
        return Response({"error": "Retrieval service unavailable"},
                        status=status.HTTP_503_SERVICE_UNAVAILABLE)
```
- Same model, but `input_type="query"`: the model is trained so a *question* lands near its
  *answer*, even though questions and answers are worded differently.
- `[0]` then `[0]` → first result, first vector → one list of 1024 numbers.
- ⚠️ **Bug:** on failure it *returns* a web Response object instead of numbers. The caller
  (`retrieve`) then hands that object to the database search, which crashes. It only "works" because
  `ask()` catches that crash. The real Voyage error is lost. Fix: delete the `try/except` here (and
  the two imports) and let the error rise to `ask()`, which already handles it.

## `rag/indexer.py` — chunk → embed → store, for one post

```python
from django.db import transaction
from blog.models import Post
from rag.chunking import split_post
from rag.embeddings import embed_post_chunks
from rag.models import Sentence
```

```python
def index_post(post: Post) -> int:
    chunks = split_post(post.content)
```
Step 1: the post's text → chunk dicts.

```python
    """ Deliberately OUTSIDE the transaction: ... """
    vectors = embed_post_chunks(chunks, post.title)
```
Step 2: one Voyage call → one vector per chunk. (The `""" ... """` lines in the middle of this
function are plain strings used as comments; Python creates and ignores them.) It's done *before*
the transaction because waiting seconds for the internet inside a transaction would lock the database.

```python
    if len(vectors) != len(chunks):
        raise RuntimeError(f"Embedding mismatch for '{post.title}': "
                           f"{len(chunks)} chunks but {len(vectors)} vectors.")
```
A safety check: if the counts differ, pairing them up below would attach the wrong vector to a sentence.
`raise RuntimeError(...)` = stop with an error.

```python
    with transaction.atomic():
        Sentence.objects.filter(post=post).delete()
        Sentence.objects.bulk_create(
            [
                Sentence(
                    post=post,
                    para_index=c["para_index"],
                    sent_index=c["sent_index"],
                    text=c["text"],
                    section=(c["section"] or "")[:200],
                    is_code=c["is_code"],
                    embedding=v,
                )
                for c, v in zip(chunks, vectors)
            ],
            batch_size=500,
        )
    return len(chunks)
```
Step 3: store.
- `transaction.atomic()` → **all or nothing**. If anything fails inside, the delete is undone too.
  Someone searching at that moment sees either the full old index or the full new one.
- Delete the old sentences, then insert the new ones → running it twice never creates duplicates.
- `zip(chunks, vectors)` pairs item 1 with item 1, 2 with 2… `for c, v in zip(...)` gives each pair.
- `(c["section"] or "")[:200]` → empty if missing, then cut to 200 characters (the column's limit).
- `bulk_create` inserts many rows in a few database trips (max 500 per trip) instead of one trip per row.

```python
def delete_sentences(post: Post) -> int:
    deleted_count, _ = Sentence.objects.filter(post=post).delete()
    return deleted_count
```
Remove all of a post's sentences; `.delete()` returns `(total, details)`.

## `rag/retrieval.py` — question → closest sentences

```python
from django.db import connection, transaction
from pgvector.django import CosineDistance
from rag.embeddings import embed_query
from rag.models import Sentence

DEFAULT_K = 8
HNSW_EF_SEARCH = 400
```
- `connection` → lets you run a raw SQL command. `CosineDistance` → the distance calculation.
- `k` = how many sentences to return.
- `HNSW_EF_SEARCH` → how many candidates the HNSW index looks at. The default (40) **missed** the
  staging-password answer — HNSW is approximate. 400 finds it and is still fast at ~2,000 rows.

```python
def retrieve(question: str, k: int = DEFAULT_K) -> list[dict]:
    if not question or not question.strip():
        return []
    query_vector = embed_query(question.strip())
```
Empty question → empty list, no paid call. Otherwise turn the question into 1024 numbers.

```python
    with transaction.atomic():
        with connection.cursor() as cursor:
            cursor.execute(f"SET LOCAL hnsw.ef_search = {int(HNSW_EF_SEARCH)}")
        rows = list(
            Sentence.objects.filter(post__status="published", embedding__isnull=False)
            .annotate(distance=CosineDistance("embedding", query_vector))
            .order_by("distance")
            .select_related("post")[:k]
        )
```
- `SET LOCAL` changes a PostgreSQL setting **only until this transaction ends**, so it can't affect
  other queries. `int(...)` makes sure only a number goes into the SQL (safety habit against
  **SQL injection**, where attackers sneak commands into SQL text).
- `filter(post__status="published", ...)` → `post__status` follows the link to the post and checks
  its status: drafts are never searched. `embedding__isnull=False` → skip rows without a vector.
- `annotate(distance=...)` → add a computed column `distance` to each row.
- `order_by("distance")` → closest first. `[:k]` → only the top k (SQL `LIMIT`).
- `select_related("post")` → fetch each post in the same query.
- `list(...)` → **run it now**, inside the transaction. QuerySets are lazy; without `list` it would
  run later, after `SET LOCAL` has expired.

```python
    return [_to_dict(row) for row in rows]
```

```python
def _neighbour_text(sentence: Sentence, offset: int) -> str | None:
    neighbour = Sentence.objects.filter(
        post_id=sentence.post_id,
        para_index=sentence.para_index,
        sent_index=sentence.sent_index + offset,
    ).first()
    return neighbour.text if neighbour else None
```
- Find the sentence just before (`offset=-1`) or after (`+1`) in the **same paragraph**.
- `.first()` → the row, or `None` if there isn't one (first/last sentence of a paragraph).
- `str | None` → "returns text or nothing".

```python
def _to_dict(sentence: Sentence) -> dict:
    return {
        "hit": sentence.text,
        "before": _neighbour_text(sentence, -1),
        "after": _neighbour_text(sentence, +1),
        "section": sentence.section,
        "post_title": sentence.post.title,
        "post_slug": sentence.post.slug,
        "distance": sentence.distance,
        "para_index": sentence.para_index,
        "sent_index": sentence.sent_index,
    }
```
Turn a database row into a plain dictionary so the rest of the code doesn't need Django.
(Note: `before`/`after` are collected but not sent to OpenAI yet.)

## `rag/citations.py` — hits → numbered sources

```python
from django.urls import reverse
```
`reverse(name, kwargs=...)` builds a URL from its name — the opposite of URL matching.

```python
def _unique_hits(hits: list[dict]) -> list[dict]:
    unique = []
    seen = set()
    for hit in sorted(hits, key=lambda h: h["distance"]):
        address = (hit["post_slug"], hit["para_index"], hit["sent_index"])
        if address in seen:
            continue
        seen.add(address)
        unique.append(hit)
    return unique
```
- `sorted(..., key=lambda h: h["distance"])` → a **new** list sorted by distance, closest first.
  `lambda h: h["distance"]` is a tiny nameless function: "given a hit, give back its distance".
- `address` is a **tuple** (an unchangeable list) — post + paragraph + sentence. Tuples can go in a
  set; lists can't.
- Skip any sentence already seen. Because we sorted first, the copy we keep is the best-scoring one.

```python
def build_sources(hits: list[dict]) -> list[dict]:
    return [
        {
            "post": hit["post_title"],
            "section": hit["section"],
            "sentence": hit["hit"],
            "link": reverse("blog:post_detail", kwargs={"slug": hit["post_slug"]}),
            "score": round(1 - hit["distance"], 4),
        }
        for hit in _unique_hits(hits)
    ]
```
- The **one** numbered list used for both the prompt and the JSON: source `[1]` in the prompt is
  `sources[0]` in the response.
- `link` → `/blog/<slug>/`. `score` → `1 − distance` so that **higher = better**, rounded to 4 decimals.

```python
def format_citations(hits: list[dict]) -> list[str]:
    citations = []
    for hit in _unique_hits(hits):
        link = f"/posts/{hit['post_slug']}/"
        section = hit["section"] or "(no section)"
        number = len(citations) + 1
        citations.append(
            f"[{number}] {hit['post_title']} - {section} "
            f"(para {hit['para_index']}, sentence {hit['sent_index']})\n"
            f'    "{hit["hit"]}"\n'
            f"    {link}"
        )
    return citations
```
A text version for the shell (Week 2). `or` → fallback when section is empty. Numbering uses
`len(citations) + 1` so skipped duplicates don't leave gaps. Three f-strings side by side join into
one. ⚠️ Its `/posts/` link 404s (the real page is `/blog/<slug>/`).

## `rag/answer.py` — sources → prompt → OpenAI → answer

```python
import logging
import os
from openai import OpenAI
from rag.citations import build_sources
from rag.retrieval import retrieve
from rest_framework.response import Response
from rest_framework import status
```
- `logging` → write error details to the terminal/log for *you*, while users get a short message.
- ⚠️ The two `rest_framework` imports are only used by the buggy `except` in `_call_llm` (below).

```python
MODEL = os.environ.get("OPENAI_MODEL", "gpt-4.1-mini")
NOT_FOUND = "not found"
K = 8
MAX_DISTANCE = 0.80
```
- Model name from `.env`, or the default.
- `NOT_FOUND` → the exact refusal text, defined once.
- `K` → retrieve 8 sentences.
- `MAX_DISTANCE` → if even the closest sentence is farther than 0.80, treat the question as unanswerable.

```python
PROMPT_RULES = """\
You are a RAG assistant. Follow these rules:
- Use only the numbered sources below
- Do not use outside knowledge
- If the answer is not in the sources, reply with exactly: not found
- Refer to sources as [1], [2], [3]
- Keep the answer short"""
```
The instructions sent to the AI. `"""` allows text over several lines; the `\` after it avoids a
blank first line. "Reply with exactly: not found" makes refusals easy to detect in code.

```python
logger = logging.getLogger(__name__)
_client = None
```
- A logger named after this file (`rag.answer`).
- `_client` will hold the OpenAI connection, created later.

```python
class AskError(Exception):
    """An outside service (Voyage, the vector search, OpenAI) failed. ..."""
```
A **custom error type**. The view catches exactly this one and turns it into a 502.

```python
def _get_client() -> OpenAI:
    global _client
    if _client is None:
        _client = OpenAI()
    return _client
```
- Create the OpenAI connection the first time it's needed, then reuse it (**lazy** creation).
- Why not at the top of the file? `OpenAI()` errors immediately without an API key, and that would
  crash every page that imports this file.
- `global _client` → "I mean the file-level `_client`, not a new local one".

```python
def build_prompt(question: str, sources: list[dict]) -> str:
    lines = [
        f"[{n}] {s['sentence']} (Post: {s['post']}, Section: {s['section'] or 'none'})"
        for n, s in enumerate(sources, start=1)
    ]
    return f"{PROMPT_RULES}\n\nQuestion: {question}\n\nSources:\n" + "\n".join(lines)
```
- Number the sources from 1 (`start=1`). `\n` = new line. `"\n".join(lines)` glues the lines with
  new lines between them.
- Result: rules, blank line, the question, blank line, `Sources:`, `[1] ...`, `[2] ...`.

```python
def _call_llm(prompt: str) -> str:
    try:
        response = _get_client().chat.completions.create(
            model=MODEL,
            messages=[{"role": "user", "content": prompt}],
            temperature=0,
        )
        return (response.choices[0].message.content or "").strip()
    except Exception as e:
        return Response({"error": "Answer service unavailable"},
                        status=status.HTTP_503_SERVICE_UNAVAILABLE)
```
- One chat request: the conversation is a single "user" message containing the whole prompt.
- `temperature=0` → least random, so the same question gives the same answer.
- The reply text lives at `response.choices[0].message.content`. `or ""` protects against `None`.
- ⚠️ **Bug:** on failure it *returns* a Response object instead of text. `ask()` then calls `.strip()`
  on it → `AttributeError` → a **500 crash**. Fix: delete the `try/except` (and the two imports);
  `ask()` already catches errors properly.

```python
def _is_not_found(reply: str) -> bool:
    return reply.strip().rstrip(".").lower() == NOT_FOUND
```
`" Not found. "` → `"not found"` → matches. Tolerates capital letters and a full stop.

```python
def ask(question: str) -> dict:
    not_found = {"answer": NOT_FOUND, "sources": []}

    try:
        hits = retrieve(question, k=K)
    except Exception as exc:
        logger.exception("Retrieval failed for question: %r", question)
        raise AskError("Search is unavailable right now. Please try again.") from exc
```
- If search fails for any reason: write the full error (with traceback) to the log, then raise the
  safe `AskError`. `from exc` keeps the original error attached for debugging. `%r` prints the
  question in quotes.

```python
    if not hits or hits[0]["distance"] > MAX_DISTANCE:
        return not_found
```
**Gate 1** (before the AI): nothing found, or nothing close enough → "not found" without paying
for an OpenAI call.

```python
    sources = build_sources(hits)
    try:
        reply = _call_llm(build_prompt(question, sources))
    except Exception as exc:
        logger.exception("LLM call failed for question: %r", question)
        raise AskError("The answer service is unavailable right now. Please try again.") from exc
```
Number the sources, build the prompt, ask OpenAI. Failures → `AskError`.

```python
    if _is_not_found(reply):
        return not_found
    return {"answer": reply, "sources": sources}
```
**Gate 2** (after the AI): if the model said "not found", return no sources (never "not found" +
sources). Otherwise, the answer and its sources.

## `rag/services.py` — ⚠️ unused, older version
`save_sentences(post)` chunks and stores sentences **without vectors**, with no transaction. Nothing
calls it. If something did, it would replace good rows with vector-less ones. Safe to delete.

## `rag/views.py`, `rag/admin.py`
Default empty files. (The Sentence admin lives in `blog/admin.py`.)

## `rag/chunking_explaination.txt`, `rag/snippet.txt`
Your notes and a regex cheat-sheet. Not code.

---

# Part 7 — The tests

Run everything with `pytest` (or `pytest --reuse-db` if Neon complains that `test_neondb` already
exists). Tests run against a **temporary copy** of the database that is thrown away afterwards, so
they never touch your real posts.

Tools used in tests:
- `APIClient()` (DRF) → a fake browser/Postman. `client.post(url, data, format="json")` sends JSON.
- `client.force_authenticate(user=...)` → pretend to be logged in, skipping tokens.
- `client.credentials(HTTP_AUTHORIZATION="Bearer ...")` → attach a real token to every request.
- `patch(...)` / `mocker.patch(...)` → replace a function with a fake for the duration of a test.
  **Rule:** patch the name *where it is used* (`blog.api.views.ask`), not where it was defined.
- `assert something` → if `something` is False, the test fails.
- `@pytest.mark.django_db` → this test may use the database.
- `@pytest.fixture` → reusable setup; a test asks for it by naming it as a parameter.
- `@pytest.mark.parametrize` → run one test several times with different inputs.

## `rag/tests/test_chunking.py`
| Test | Checks |
|---|---|
| `test_abbreviation_stays_together` | "See e.g. this works." stays one sentence. |
| `test_short_fragment_is_glued` | "Yes." (1 word) joins "Hello world." |
| `test_heading_is_not_a_chunk` | A heading becomes `section`, not a chunk. |
| `test_code_block_stays_whole` | A code block containing a dot is one `is_code` chunk. |

## `rag/tests/test_ask.py`
- `FAKE_HIT` → one search result in the exact shape `retrieve()` returns.
- The `client` fixture is already logged in (`force_authenticate` with an unsaved user → no database needed).

| Test | Fakes | Checks |
|---|---|---|
| `test_no_token_is_401` / `test_invalid_token_is_401` | `ask` | 401, and `ask` was never called (no paid work for strangers). |
| happy path | `retrieve` → 1 hit, `_call_llm` → an answer | 200, the exact source dict (link, score 0.7), the prompt contains `[1] ...`. |
| empty retrieval | `retrieve` → `[]` | "not found", empty sources, OpenAI never called. |
| Voyage failure | `embed_query` raises | 502, safe message, internal error text not leaked. |
| OpenAI failure | `_call_llm` raises | 502, safe message. |
| invalid question ×5 | — | `{}`, `""`, `"   "`, `null`, `123` → 400. |
| too long | — | 501 characters → 400. |
| far-away hits | `retrieve` → distance 0.95 | Gate 1 → "not found". |
| model refusal | `_call_llm` → "Not found." | Gate 2 → empty sources. |

## `blog/tests/test_auth_visibility.py`
| Test | Checks |
|---|---|
| `test_ask_ai_no_token` | 401, `ask` not called. |
| `test_ask_ai_valid_token` | Creates a user, logs in at `/api/token/`, sends `Bearer <access>`, gets 200; `ask` called once with `"hello"`. |
| `posts` fixture | Creates one published post and one draft. |
| `test_draft_not_in_list` | The list's `results` contain only the published slug. |
| `test_draft_detail_404` / `test_published_detail_200` | Draft → 404, published → 200. |
| `test_html_draft_page_404` | The HTML page also hides drafts. |

## `core/tests.py`
Uses Django's `TestCase` class style (`setUp` runs before each test; `self.assertEqual(a, b)` instead
of `assert a == b`). Tests: register new user (201), duplicate (400), short password (400, no user
created), login right/wrong password (200 with tokens / 401), refresh valid/invalid (200 / 401),
and a real Bearer token unlocking `ask_ai` (200).

---

# Part 8 — Helper scripts

## `populate_posts.py` — load 25 posts with categories, tags and authors
Run it inside the Django shell: `python manage.py shell`, then
`exec(open("populate_posts.py").read())`.
- `CATEGORIES`, `TAGS`, `AUTHORS` → lists of names/slugs to create if missing.
- `_get_or_create_named(model, name, slug=None)` → finds a row by slug, then by name; creates it if
  neither exists; fills in a missing slug. Returns `(object, created?)`.
  `model._meta.fields` = the list of the model's columns (used to check it has a `slug`).
- `POSTS_DATA` → a long list of dictionaries, one per post (`title`, `slug`, `excerpt`, `content`,
  `status`, `published_date`, `category_slug`, `tag_slugs`, `author_name`). This is most of the file's
  2,300 lines — it's data, not logic.
- The loops at the bottom: create categories/tags/authors (remembering them in dictionaries like
  `categories_by_slug` for quick lookup), then for each post:
  find its category and author (skip with a message if missing), turn the date text into a real date
  (`parse_datetime`; `make_aware` adds the UTC time zone if it has none; published posts with no date
  get `timezone.now()`), `update_or_create` the post by slug, then `post.tags.set(...)` to attach tags.
- Finally prints how many were created/updated.
- Like `load_posts`, it does **not** index for AI search — use the admin Reindex action afterwards.

## `eval_ask.py` — ask the 15 evaluation questions
```python
import time
import requests
URL = "http://127.0.0.1:8000/api/posts/ask_ai/"
QUESTIONS = [ ("question", "expected sentence"), ... ]
```
- `requests` sends real HTTP requests to your running server (like Postman, from Python).
- `QUESTIONS` → a list of **pairs** (tuples): the question and what should come back.
- The loop: `enumerate(QUESTIONS, start=1)` numbers them; `'='*60` prints 60 `=` signs;
  `requests.post(URL, json={...}, timeout=60)` sends the question (give up after 60 s);
  `res.json()` reads the reply; prints the answer and the first two sources (`[:2]`, each cut to 80
  characters with `[:80]`). `time.sleep(25)` waits 25 s between questions because of the Voyage rate
  limit (3 requests/minute).
- ⚠️ Since `ask_ai` now needs a token, this script will get **401** for every question. It needs an
  `Authorization: Bearer <access>` header (log in first with `requests.post(".../api/token/", ...)`).

---

# Part 9 — Five journeys through the whole system

## Journey 1 — You open `/blog/?category=investments` in a browser
1. The request passes through **middleware** (security, session, CSRF…).
2. `blog-project/urls.py`: not `admin/`, not `api/register/`… → `include('blog.urls')`.
3. `blog/urls.py`: `"blog/"` matches → `views.blog_list(request)`.
4. `blog_list` reads `request.GET.get("category")` → `"investments"`, loads published posts, narrows
   them by category (or 404 if no such category).
5. `render(...)` fills `post_list.html`, which `extends` `core/base.html`.
6. The browser receives HTML; Tailwind (loaded from the internet) styles it.

## Journey 2 — Postman: `GET /api/posts/?search=pgvector&page=2`
1. URLs: `''` → `blog.urls` → `api/` → `blog/api/urls.py` → router → `PostViewSet`, action "list".
2. `JWTAuthentication` runs — no token, so you're anonymous. No permission class → allowed.
3. `get_queryset()` → published posts only (+ `select_related` / `prefetch_related`).
4. `SearchFilter` keeps posts whose title/excerpt/content/author contains "pgvector".
5. `StandardPagnition` cuts out page 2 (posts 6–10).
6. `PostSerializer` turns each into JSON (category/author/tags as names).
7. Response: `{"count": ..., "next": ..., "previous": ..., "results": [...]}` with status 200.

## Journey 3 — Sign up, log in, refresh
1. `POST /api/register/ {"username","email","password"}` → `core.views.register` → checks → `create_user`
   (password hashed) → **201** `{"id", "username"}`.
2. `POST /api/token/ {"username","password"}` → simplejwt checks the password →
   **200** `{"access": "eyJ...", "refresh": "eyJ..."}` (wrong password → 401).
3. Later: `POST /api/token/refresh/ {"refresh": "eyJ..."}` → **200** `{"access": "<new one>"}`.

## Journey 4 — `POST /api/posts/ask_ai/` with `Authorization: Bearer <access>`
```
views.ask_ai
 ├─ JWTAuthentication: token valid → request.user = you      (invalid/missing → 401, stop)
 ├─ IsAuthenticated: yes
 ├─ validate question: text? not blank? ≤ 500 chars?          (no → 400, stop)
 └─ answer.ask(question)
     ├─ retrieval.retrieve(question, k=8)
     │    ├─ embeddings.embed_query → Voyage → 1024 numbers
     │    └─ SQL: published sentences, ordered by cosine distance, top 8
     │       + before/after neighbours
     ├─ Gate 1: best distance ≤ 0.80?                           (no → "not found", stop)
     ├─ citations.build_sources → [{post, section, sentence, link, score}, ...]
     ├─ build_prompt → rules + question + "[1] ... [2] ..."
     ├─ _call_llm → OpenAI → "The password is river-stone-19 [1]."
     ├─ Gate 2: is the reply "not found"?                       (yes → no sources)
     └─ {"answer": ..., "sources": [...]}
 → Response 200      (Voyage/OpenAI failure → AskError → 502)
```

## Journey 5 — You click **Save** on a post in `/admin/`
1. Admin login uses **sessions** (a cookie), not JWT, and only lets in staff users.
2. `PostAdmin.save_model` → `super().save_model` stores the post.
3. Draft → `delete_sentences` → banner "removed N sentences".
4. Published → `index_post`:
   `split_post` (sentences) → `embed_post_chunks` (one Voyage call) → `transaction.atomic`:
   delete old rows, `bulk_create` new rows with vectors → banner "Indexed N sentences".
   Voyage fails → yellow warning; the post is still saved.
5. Delete a post → `get_deleted_objects` lets it through → the post is deleted, and CASCADE deletes
   its sentences.

---

# Part 10 — Known problems and unused files

Honest list, most important first. None of these are needed to understand the code; they're here so
nothing surprises you.

| # | Where | Problem | Effect |
|---|---|---|---|
| 1 | `blog/api/views.py` ViewSets | No permission class on create/update/delete | **Anyone** can `POST`/`PUT`/`DELETE` posts, categories, tags, authors via the API without a token. Usual fix: `permission_classes = [IsAuthenticatedOrReadOnly]`. |
| 2 | `rag/answer.py` `_call_llm` | `return Response(...)` on failure | An OpenAI failure becomes a **500 crash** instead of a clean 502. Remove the `try/except` and the two DRF imports. |
| 3 | `rag/embeddings.py` `embed_query` | Same `return Response(...)` pattern | Voyage failures give a 502 only by luck; the real error is hidden in the logs. Same fix. |
| 4 | `eval_ask.py` | Sends no token | Every question now gets 401. |
| 5 | `blog-project/settings.py` | Switches to SQLite when the command contains `test` | `python manage.py test` crashes. Use `pytest`. |
| 6 | `rag/chunking.py` `split_post` | Heading directly followed by text | That first paragraph is never indexed, and `section` holds the whole paragraph. |
| 7 | `core/views.py` `register` | `.strip()` on `null`/numbers | `{"username": null}` → 500 instead of 400. |
| 8 | `rag/citations.py` `format_citations` | `/posts/<slug>/` link | 404s (only used in the shell). |
| 9 | `blog/pagination.py` | Not connected to any URL | Unused duplicate of `blog_list`. |
| 10 | `rag/services.py` | Not called anywhere | Old writer without vectors. |
| 11 | `core/static/core/css/style.css` | No template loads it | Unused. |
| 12 | `core/urls.py` `about/`, `contact/`, `blog/<slug>/` | Shadowed by `blog.urls` | Never reached. Other core practice pages (`/hello/`, `/year/<n>/`…) are public. |
| 13 | Small leftovers | `import django_filters` (api/views), `from django.conf import settings` (blog/views), `status` (core/views), `default="DATABASE_URL"` (settings) | Harmless, just unused/confusing. |

---

**Next:** read [HOW_IT_WORKS_TOGETHER.md](HOW_IT_WORKS_TOGETHER.md) for how all these files connect:
the layers, the database relationships, the life of a post, a question and a user, and the settings
that plug everything together.

*End of guide. If any line still isn't clear, ask about that line — that's the best way to learn it.*
