.PHONY: setup dev build deps reinstall

# Install gems only (use after Ruby upgrades or when `make dev` complains).
deps:
	bundle install

# Force-resolve and reinstall gems from lockfile (slower; fixes broken native extensions).
reinstall:
	bundle install --redownload

# Install gems, prepare DB, clear logs/tmp (does not start the server).
setup:
	bin/setup --skip-server

# Development app server (see bin/dev). Runs bundle install only if gems are missing/outdated.
dev:
	bundle check || bundle install
	bin/dev

# Production-style compile check (matches Dockerfile: bundle + assets:precompile).
build:
	bundle install
	RAILS_ENV=production SECRET_KEY_BASE_DUMMY=1 bin/rails assets:precompile
