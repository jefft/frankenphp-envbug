# FrankenPHP env-propagation bug (CGI mode)

Illustrating https://github.com/php/frankenphp/issues/1674

FrankenPHP 8.4.22, `php {}` block without `worker` (CGI mode).

`env` directives in both the `frankenphp {}` global block and the `php {}`
server block fail to propagate to PHP — `getenv('FOO')` returns `false`
on a significant fraction of requests. Shell-level env vars fare slightly
better but are still intermittent.

`num_threads` doesn't matter — 1, 4, or default all exhibit the bug.

## Files

- `repro.sh` — runs three variants, 30 requests each, counts failures
- `Caddyfile-php.caddyfile` — `env` in `php {}` block
- `Caddyfile-global.caddyfile` — `env` in `frankenphp {}` global block
- `Caddyfile-shell.caddyfile` — no `env` directive; env passed via shell
- `index.php` — prints `getenv('FOO')`

## Typical output

```
=== env in php {} block ===
  OK: 9 / 30, FAIL: 21
=== env in frankenphp {} ===
  OK: 9 / 30, FAIL: 21
=== shell env vars ===
  OK: 15 / 30, FAIL: 15
```

(Actual counts vary between runs — it's a race.)

## Workaround

Don't rely on FrankenPHP to propagate env vars in CGI mode.
Use `$_SERVER['REQUEST_URI']` (always available from the HTTP request)
to detect conditions, and call `putenv()` / `define()` in PHP before
the values are read.
