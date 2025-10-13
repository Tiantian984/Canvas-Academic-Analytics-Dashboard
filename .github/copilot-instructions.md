<!-- Copilot instructions for project3-group2 -->
# Quick agent guide — project3-group2

This file contains focused, actionable guidance for AI coding agents working on this repository. Keep changes minimal and reference the listed files when in doubt.

- Project purpose: A small Sinatra app that queries Canvas (Carmen) APIs to build an "Assignments Archive" dashboard and PDF transcript. Key entry point: `main.rb`.

- Environment: API token is loaded from environment variable `CANVAS_TOKEN` (see `.env` usage in `check_token.rb` and `main.rb`). Always ensure `ENV['CANVAS_TOKEN']` is present before making API calls.

- Major components and where to look:
  - Web server / routes: `main.rb` — Sinatra routes, helper methods (`build_assignments_archive`, `ensure_token!`, static passthroughs), and JSON endpoints `/summary`, `/terms`, `/search`, `/export_pdf`, `/output/:filename`.
  - Canvas API client: `lib/carmen_client.rb` — wraps Canvas REST endpoints via HTTParty. Methods to reference: `get_current_courses`, `get_assignments`, `get_all_upcoming_assignments`, `get_grades` (used by `main.rb` and `gradesASearch`). Use `make_request` for unified error handling.
  - Search & PDF export: `lib/gradesASearch.rb` — course search logic and `Prawn`-based PDF export (`export_transcript_pdf` writes to `output/`).
  - Frontend: `app.js` and `index.html`/`output/index.html` — client code calls `/summary` and `/terms` and renders charts and tables.

- Dependencies: see `Gemfile` — `dotenv` (load .env locally), `httparty` (HTTP calls), `prawn` (PDF generation - required by `gradesASearch.rb`). Add gems to Gemfile and run `bundle install` when adding native gems.

- Conventions & patterns to follow (specific to this repo):
  - Token handling: prefer `ENV['CANVAS_TOKEN']` and use `check_token.rb` as a diagnostic. Do not hard-code tokens.
  - API responses: `lib/carmen_client.rb#make_request` returns parsed JSON on success and a hash with `{'error'=>true, 'message'=>...}` on failure. Code that consumes client methods should handle both Array and error-hash results (see `main.rb` guards like `return [] unless courses.is_a?(Array)`).
  - Public/static files: Sinatra is configured to serve static files from the repository root (`set :public_folder, File.expand_path('.', __dir__)`). When adding assets, ensure paths align with `app.js` and `main.rb` static routes.
  - Output files: `lib/gradesASearch.rb#export_transcript_pdf` writes PDFs to `output/`. Keep `output/` as the download host for `/output/:filename` route.

- Helpful examples to copy or modify:
  - To iterate current courses: `CarmenClient.new(TOKEN).get_current_courses` (see `main.rb` and `lib/gradesASearch.rb`).
  - To create an endpoint that returns JSON: use `helpers.json_ok(obj)` from `main.rb` to ensure pretty JSON and correct content-type.

- Tests & local runs (developer workflow):
  - Run locally: set `CANVAS_TOKEN` in a `.env` file (or environment), then run `ruby main.rb` (Sinatra defaults to port 4567). Use `check_token.rb` to validate token loading.
  - Lint/type: none configured. For gem changes, run `bundle install` and then start the server.

- Integration notes and limitations (discovered in code):
  - `lib/data_processor.rb` exists but is empty — take care when adding logic referenced by `main.rb` (it expects `Processor.build_assignments_archive`). If you implement it, maintain the input shape: `courses:`, `grades_map:`, `days:`, `upcoming_limit:`, `rounding:`.
  - Error handling is minimal: many methods return error hashes rather than raising. Preserve that behavior unless you update `main.rb` consumers.

- If you edit endpoints or output shapes, update `app.js` accordingly (it expects fields like `summary.total_assignments`, `terms[].term_name`, `term_counts`, `courses[].assignments`).

If anything here is unclear or you want more detail about tests, CI, or deployment, tell me what area to expand and I will iterate.
