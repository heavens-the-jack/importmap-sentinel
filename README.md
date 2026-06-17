# importmap-sentinel

CDN fallback management for [importmap-rails](https://github.com/rails/importmap-rails).

Automatically selects a healthy CDN URL at request time by probing each candidate
with a HEAD request and falling back to the next one if a CDN is unreachable.

## Installation

Add to your application's `Gemfile`:

```ruby
gem "importmap-sentinel"
```

Then run:

```sh
bundle install
```

## Usage

### 1. Define fallback candidates in `config/importmap.rb`

```ruby
pin "lit", candidates: [
  "https://cdn.jsdelivr.net/npm/lit@3/index.js",
  "https://esm.sh/lit@3",
  "https://unpkg.com/lit@3/index.js"
]

# Regular pins work unchanged
pin "react", to: "https://cdn.jsdelivr.net/npm/react@18/index.js"
```

### 2. Use the helper in your layout

Replace (or use alongside) the standard `javascript_importmap_tags`:

```erb
<%= javascript_importmap_tags_with_fallback %>
```

This renders an inline `<script type="importmap">` with the first reachable URL
already resolved for each package.

## How it works

1. **`Importmap::Map` extension** — stores the `candidates:` list alongside the
   regular `pin` data via `Module#prepend` (non-destructive).
2. **`HealthChecker`** — sends a HEAD request to each candidate URL (3 s timeout
   by default). HTTP < 400 → alive; ≥ 400 or network error → dead.
3. **`Resolver`** — iterates candidates in order, picks the first alive URL.
   If all candidates are unreachable, falls back to the first one.
4. **Helper** — wraps the resolved importmap JSON in
   `<script type="importmap">` and returns it as an HTML-safe string.

## Configuration

The `HealthChecker` timeout can be customised if you inject a checker manually:

```ruby
checker = Importmap::Sentinel::HealthChecker.new(timeout: 5)
javascript_importmap_tags_with_fallback(checker: checker)
```

## Requirements

| | Version |
|---|---|
| Ruby | >= 3.1.0 |
| Rails / railties | >= 7.0 |
| importmap-rails | >= 2.0 |

## Development

This project uses Docker for development. No local Ruby installation is required.

```sh
# Start the development container
docker compose run --rm gem bash

# Run the test suite
bundle exec rake test
```

## License

[MIT](https://opensource.org/licenses/MIT)
