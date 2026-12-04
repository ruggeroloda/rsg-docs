# Link check, 4 Dec 2026

_Claude Fable, asked by Ruggero after a Reddit comment on link building with Claude. Working files (Mac only, not in git): `_work/link-reclaim-20261204/` (`all-linked.tsv`, `live.tsv`, `staging.tsv`, `crawl.sh`)._

**Result: no link-reclamation job.** Every linked page that should be live is live.

## What was checked
- Sources: Bing Webmaster links (pull of 21 Nov, 1,026 linked URLs) + Search Console "top linked pages" (15 Nov, 1,000 URLs) = 1,552 linked RSG URLs.
- All 1,552 requested on live (about 1 a second): 1,537 end on a live page (1,491 direct, 46 through one redirect). The 1,423 that are published pages all answer 200.
- The 71 linked listing URLs requested on staging (categories build): all resolve; `cushioning` → `daily-trainer` works, brand versions too; `/reviews/all/cushioning-2/` takes two hops. HOKA listings still on the old slug there (the slug change has its own redirect crawl, `content/brand-names-2026-11-25/PLAN.md`).

## Dead linked URLs (9) and who links to them
| URL | Linking pages | State of the links |
|---|---|---|
| `/2019/03/asics-metaride-preview/` | Podiatry Arena (2 threads), behej.com (blog pages 85, 88) | Podiatry Arena live, `nofollow`; behej.com answered 403, not verified. **Fixed 4 Dec: 301 → `/2020/02/asics-evoride-review/`** |
| `/overview/` × 6 (Dynaflyte 3 Lite-Show, Aerobounce 2, Metcon 4, La Sportiva Mutant, Speedcross 4, MetaRide) | 4 scraper sites that copied RSG reviews | Pages gone or unreachable: nothing to recover |
| `/guide/best-hoka-one-one-running-shoes/` (redirects to `/?post_type=guide&p=24717`, 404) | 1 scraper site | Same; the redirect itself is a small bug, left (Ruggero: no) |
| Flat-feet ebook PDF | 1 Singapore forum post | 403, not verified |

## Weak redirects, left as they are (Ruggero: no)
- `/guide/best-marathon-running-shoes/` (10 sites, 9 of them one network of Australian physio clinics) → the general best-shoes list; no marathon list exists.
- `/reviews/all/lightweight-2/`, `racing-2`, `minimalist-2`, `/reviews/k-swiss-2|karhu-2|merrell-2/all/` (15 sites, minor) → `/reviews/` although the real listing exists.

## Notes
- **Rate limit:** live answered 429 on 8 uncached `/guide/` and `/overview/` requests near the end of a ~1 request/second crawl of 1,552 URLs. Slow down (or pause) on uncached URLs in the HOKA redirect crawl.
- Bing and Search Console are partial views of the links; a paid link index would show more.
- Link building as a project was judged low priority: about 3/4 of the lost clicks happened at unchanged rank (`analytics/core-updates/REPORT-2026-11-20.md`); the route to traffic stays the publishing plan.
