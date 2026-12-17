FROM python:3.13-slim

WORKDIR /app

# Copy the package list first: Docker reuses this layer until the list changes,
# so changing app.py does not reinstall everything.
COPY requirements.txt .
RUN pip install --no-cache-dir --root-user-action=ignore -r requirements.txt

COPY app.py .

# Do not run the app as root.
RUN useradd --no-create-home appuser
USER appuser

EXPOSE 5000

# gunicorn is a production web server; "flask run" is only for development.
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "--access-logfile", "-", "--no-control-socket", "app:app"]
