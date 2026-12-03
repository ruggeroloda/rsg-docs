# Amazon UK test: product links instead of search (3 Dec 2026)

**Live 3 Dec 2026 07:43 UTC** (theme `13429b8`, tag `live-20261203-074311`, Ruggero "deploy to live"; change log row 176).

## Why
- The UK Associates account (`runshogur-21`) has no Creators API since ~5 Sep 2026 (`AssociateNotEligible`: needs 10 qualifying sales in 30 days). Without the API the price engine has no Amazon UK offers, so UK/IE visitors get a "Check price" link to an Amazon **search** page.
- Amazon UK, 3 Nov – 2 Dec 2026 (Ruggero's screenshot): 410 clicks, 3 items ordered (0.73 %), £18.45 ordered revenue (about £6 per item: basket add-ons, not shoes), £0.38 fees. Amazon US for comparison: 4–7 % items per click (Jun–Oct, July 2.3 %).
- Our click log, 16 Nov – 2 Dec: 185 "Amazon search UK" clicks (GB 172, IE 13) over 100 shoes; top 30 shoes = 56 %.
- Ruggero 3 Dec: test it this month, go live ASAP. Faking purchases was ruled out (own/induced orders don't count and risk the account).

## What changed
- GB/IE visitors, men's, no local shop offer: "Check price" goes to `https://www.amazon.co.uk/dp/<ASIN>?tag=runshogur-21` (no price). Women's and unmatched shoes keep the search link. Everyone else unchanged. Phone price bar button reads "Check price" instead of "Search Amazon" for these.
- List: theme `includes/amazon-uk-asins.php` (post ID → ASIN, **225 of 332 reviews**, covering 145 of the 185 UK clicks = 78 %). Code: `rsg_prices_amz_uk_attr()` (PHP, `data-amz-uk` on `#rsg-dfs-data`, only the shoes on the page) and `amz()` in `js/rsg-dfs.js`.
- Click name in Umami `shop_click`: merchant **`Amazon product UK`** (search stays `Amazon search UK`). The earnings dashboard maps it to Amazon UK ("Not loaded" row).

## How the list was built (repeat monthly; stock changes)
1. DFS production (`/data/dfs.sqlite`, read-only): for each review in WordPress, up to 6 active `amazon_pool` ASINs whose US title isn't women's, newest first.
2. Built-in browser on amazon.co.uk, delivery postcode set to SW1A 1AA (site setting, no sign-in), cookies declined. In the page, `fetch('/dp/<ASIN>')` one after another (no timed pauses: a hidden tab throttles them), 3 workers, ~1,300 page reads, no captcha.
3. Pick the first ASIN whose UK title matches the model (spaces/punctuation ignored, or all model words in any order; ZoomX/Air/Gel optional), isn't women's, and shows stock ("In stock", "Only N left", "dispatched within N days"). If none shows stock but the right page exists with no stock line, it is kept (17 such).
4. Dropped by hand/filter: kids', women's (Italian "per Donna", WMNS), Gore-Tex/GTX, waterproof (Cloudrunner Wp), trail version (GT-1000 13 TR): 12.
- Findings: US child ASINs mostly open the same shoe on amazon.co.uk (25 of 29 in the first top-30 test). Some UK pages exist only as women's (Ride 18, Guide 18) → search. Older models often out of stock → search.

## Read
- **Pass:** ≥ 10 qualifying Amazon UK sales in a rolling 30 days (API back), or on the way: UK conversion from 0.73 % to ≥ 2.5 % (at 330–410 UK clicks a month, 2.5 % ≈ 10).
- Weekly: Ruggero's Amazon UK summary screenshot (Last 30 days, `runshogur-21`) with the Wednesday Amazon paste; compare with Umami `Amazon product UK` + `Amazon search UK` clicks.
- Full 30 days: ~2 Jan 2027. Inside the 2–8 Dec section baseline week: only UK Amazon link targets changed, no layout change.
- Undo: empty the array in `includes/amazon-uk-asins.php` (or revert `e68a150`) → search links everywhere.

## First look (3 Dec, evening)
- Product links fire (2 `Amazon product UK` clicks on day 1, 0 search). **Volume fell:** Amazon UK clicks ~14/day 19–30 Nov → 6, 9, 2 on 1–3 Dec: SportsShoes (live 1 Dec) now has a price for many UK shoes, and the Amazon link only shows where no UK shop has one. At 60–200 UK Amazon clicks a month, 10 sales needs 5–15 % conversion: the API target is now unlikely.
- Ruggero 3 Dec: keep it as is (shops first, Amazon UK only without a local offer). Compare Amazon UK vs SportsShoes commission per click (SportsShoes on its approval rate, sales from 1 Dec only) at the ~2 Jan read.

## Baseline: Amazon UK by day, 24 Aug – 2 Dec 2026 (Ruggero's paste 3 Dec; 27 Aug missing)
| Month | Clicks | Items ordered | Items per click | Ordered £ | Shipped items | Returned | Fees £ |
|---|---|---|---|---|---|---|---|
| Sep | 251 | 10 | 4.0 % | 47.89 | 10 | 1 | 1.90 |
| Oct | 239 | 9 | 3.8 % | 210.57 | 9 | 4 | 9.67 |
| Nov | 408 | 3 | 0.7 % | 18.45 | 2 | 0 | 0.38 |
- 100 days: 959 clicks, 22 items ordered, 23 shipped, 5 returned, £21.54 fees. Only 3 shoe-sized orders (24 Aug £129.78, 2 Oct £116.11, 7 Oct £70.55 for 2 items, one returned 23 Oct); the rest are £1–16 add-ons.
- Clicks per day: ~10 until 18 Nov, ~18 from 19 Nov (the 18 Nov "Check price" search links), while orders fell to almost nothing.
- Rolling 30 days peaked at 16 shipped items (13 net of returns) on 16 Oct: on paper above the 10-sale bar. The DFS only calls the US marketplace, so the UK API was not re-tested then (last seen refused ~5 Sep). Ruggero to check the API page in UK Associates Central when the 30-day count is ≥ 10 again.
