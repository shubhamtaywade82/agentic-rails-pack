# Sample apps for ruby-rails-architecture.md

`app/` is the worked example (sections 6 to 11 and 14). `app-after-split/` adds section 13.

Needs Ruby 3.3+, PostgreSQL 16+ and an ordinary (not superuser) database role:

    psql -c "CREATE ROLE slots LOGIN CREATEDB PASSWORD 'slots' NOSUPERUSER NOBYPASSRLS;"

The role and password are for local use only (config/database.yml). Then, in either folder:

    bundle install
    bin/rails db:create db:test:prepare
    bundle exec rspec
    bin/packwerk validate && bin/packwerk check

No Rails credentials are included; development and test do not need them.
