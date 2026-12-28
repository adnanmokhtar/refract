---
track: web-backend-django
signals:
  - { kind: file, glob: "**/manage.py",                     weight: 10 }
  - { kind: file, glob: "**/wsgi.py",                       weight: 4 }
  - { kind: file, glob: "**/asgi.py",                       weight: 4 }
  - { kind: file, glob: "**/settings.py",                   weight: 5 }
  - { kind: file, glob: "**/settings/*.py",                 weight: 5 }
  - { kind: dep,  ecosystem: pip, name: "django",           weight: 8 }
  - { kind: dep,  ecosystem: pip, name: "djangorestframework", weight: 5 }
  - { kind: dep,  ecosystem: pip, name: "django-ninja",     weight: 4 }
  - { kind: dep,  ecosystem: pip, name: "celery",           weight: 2 }
  - { kind: negative, glob: "**/Gemfile",                   weight: -10 }
  - { kind: negative, glob: "**/composer.json",             weight: -10 }
threshold: 10
exclusive-with:
  - web-backend-rails
  - web-backend-fastapi
  - web-backend-laravel
  - web-backend-express
---

# Detection: web-backend-django

`manage.py` alone selects it; so does the `django` dependency with one file signal. DRF, Ninja and Celery only tell variants apart.
`Gemfile` and `composer.json` count against it, for repos that hold several stacks.
