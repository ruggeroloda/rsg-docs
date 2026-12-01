# Search traffic read — 1 Dec 2026

_Claude, 1 Dec 2026, asked by Ruggero ("are we making progress?", then why reviews rose and comparisons fell, lists, what is left in SEO). Data: `rsg.gsc_page_day` / `gsc_query_day` (to 28 Nov), Search Console API ad hoc (search appearance, URL inspection; not loaded into `rsg`), Umami humans (to 30 Nov), competitor pages fetched 1 Dec. Follows `SEARCH-READ-2026-11-29.md`._

## Answer
Google clicks are flat against October and against last year's shape (36 % of the same weekday in 2025; the 12–19 Nov dip to 33 % recovered by 22 Nov; Black Friday 2,517 vs 7,009 = 36 %). Under the flat total: reviews 27 % → 42 % of last year, comparisons 42 % → 24 %. Both moves sit in which pages Google shows with a rich snippet. Cause not separable from the core update (started 10 Nov; completion not confirmed 1 Dec).

## Clicks per day, 12–30 Oct vs 22–28 Nov (search appearance from the API)
| | Comparisons | Reviews (road + trail) |
|---|---|---|
| All | 714 → 539 | 556 → 926 |
| Shown with a product (price) snippet | 200 → 22 | 332 → 774 |
| Shown with stars (review snippet) | 231 → 230 | 194 → 64 |
| Impressions | 39.5k → 35.4k | 70k → 164k |

### Comparisons
- The whole loss (−175) is the product snippet (−178); pages with one: 96 → 43. "X vs Y" queries: position 4.5 → 3.9, impressions flat, click-through at positions 2–3 4.9 → 3.1 %.
- Product-snippet clicks per day: ~200 (6–9 Nov) → 103 (11 Nov) → ~68 (12–15 Nov) → ~20 (from 18 Nov). Our schema changes on those days: 10 Nov new price box (`Offer` with price / InStock / priceValidUntil → `AggregateOffer` low–high; the June Rich Results test had read the old form as a merchant listing); 11 Nov `sku`/`mpn` removed; 16 Nov reader score only from 3 approved ratings (theme `9329595`); 17 Nov comparison Product `@id` = the review page's product, ratings /10.
- Search Console never reported a merchant-listing appearance for the site (Jun, Jul, Oct–Nov 2026): no result type of that name was lost.
- URL inspection (crawl 30 Nov): comparisons still pass as eligible for product snippets; Google chooses not to show them. Ghost vs Glycerin, Megablast and Nimbus 28 have no `aggregateRating` (under 3 reader ratings).
- Pages: Clifton vs Bondi price → none, 28 → 10; Ghost vs Glycerin stars → none, 12 → 1; Nimbus vs Kayano stars → none, 18 → 11; Ghost vs Adrenaline stars → none, 20 → 14; Nimbus 28 vs Bondi 9 price → stars, 16 → 24; Pegasus vs Vomero price → stars, 11 → 13; Nimbus 28 vs 27 stars kept, 20 → 27.
- Why comparisons carry only reader ratings: 21 Jun 2026 comparison schema pass left the editorial `Review` off (one review for a shoe on two URLs); 16 Nov raised the reader threshold from 2 to 3 without a check on comparisons.

### Reviews
- Gain is all in product-snippet results, from ~2.3× impressions at about the same position. "hoka bondi 9"-type queries: review 99 impressions in 19 days at position 15 → 3,854 in 7 days at position 8 (before, Google showed a comparison).
- A recovery of visibility lost Apr–Sep 2026 (impressions/day spring → Oct → week of 23 Nov): 880 v15 ~1,700 → ~80 → 2,114; Adrenaline GTS 25 ~1,000–2,500 → ~90 → 3,195; Bondi 9 ~750 → ~110 → 2,196. 155 reviews up, 46 down; winners are 2025–26 models. Click-through on the new impressions ~0.3 % at position 9.

## What other review sites mark up (one live page per type, 1 Dec)
- Single review: Product + one editor `Review` with a score, often pros/cons (RunRepeat, RTINGS, OutdoorGearLab, Tom's Guide, TechRadar, T3; Wired adds one shop offer). Believe in the Run, Doctors of Running: article only. None of the running sites puts prices in; none uses reader `aggregateRating`.
- Lists: article only (RunRepeat, RTINGS, Tom's Guide, TechRadar, T3, blogs); product list with unscored pros/cons (Runner's World, Good Housekeeping); product list with shop offers (CNET, Wired); OutdoorGearLab scores the top pick only.
- Comparisons: article only (Tom's Guide, TechRadar, Trusted Reviews), nothing (RTINGS tool), two unscored products (Runner's World). No one puts a scored review for both products on a comparison. Wirecutter and PCMag refused the request.
- So RSG's two rated products per comparison were the outlier; the lost clicks came from something competitors never had.

## Lists and "best" queries
- `/top/` lists 10 → 49 clicks/day (2.5 % of the site; 15–20 through most of 2025–26). Best right now 1.3 → 15.6 (position unreadable, bot flood); Daily Trainers 3.5 → 14.3 (position 11.1 → 7.9, volatile); Puma 4.3 → 10.9 (position flat, season); Heavy Runners old + new URL 0.4 → 4.6 (21.5 → 8.9); Beginners 0 → 3.0 (15.8 → 5.8).
- Beginners list impressions 300 → 10,000/day in a week with 3 clicks/day, much of it from India: treat as bot until shown otherwise.
- Redirected brand guides had 0.2–0.3 clicks/day each: nothing lost. "best running shoes": position ~10, 20 clicks in the week.

## Other surfaces, November 2025 → November 2026 (1–28)
Discover 5,854 → 3 clicks; image search 4,266 → 1,282; web 140,509 → 51,923. Discover is not a setting: `max-image-preview:large` on reviews, comparisons, lists and home, Pegasus 42 share image 1920 × 1440, robots.txt open. It follows publishing.

## Agreed (Ruggero, 1 Dec)
- Nothing changes on reviews, comparisons or lists before the baseline read.
- After the read: our review score in the comparison's shoe data as a **split**: half of the comparisons that show no stars, the other half untouched; read after ~2 weeks. Staging first. Not a rollout (off the industry norm).
- Proposed, not decided: the old single-offer form back on ~20 comparisons as a test (risk: "in stock" on a page that does not sell); HOKA/ASICS names and the year in the best-list title as the cheap title fixes; head-to-head rollout and a regular email as the page-view levers outside Google.
