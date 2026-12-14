# start from a Python image
FROM python:3.12-slim
# set working directory
WORKDIR /aap

# install requirements
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# copy the project
COPY . .
RUN python manage.py collectstatic --noinput

# run the server
RUN groupadd -r appuser && useradd -r -g appuser appuser
RUN chown -R appuser:appuser /app
USER appuser

EXPOSE 8000
CMD ["gunicorn", "myproject.wsgi:application", "--bind", "0.0.0.0:8000", "--workers", "3"]
