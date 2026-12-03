# Earnings dashboard (template, 25 Nov 2026)

Ruggero 25 Nov: a page to check earnings, including the current month. Chosen: **a static page rebuilt nightly on rsgmedia** after the 06:55 UTC revenue job (no new service; password-protected). Status: **built nightly on rsgmedia since 25 Nov (last step of `run_daily.sh`); public since 27 Nov at https://earnings.rsgmedia.info (user `ruggero`, password in 1Password / `_private/earnings-dashboard-login.txt`); setup `hosting/hetzner/RUNBOOK.md`.**

- `template.html`: the page. One `<script type="application/json" id="rsg-data">__DATA__</script>` block; the nightly job replaces `__DATA__` with JSON of the shape in `sample.json`. Everything else is static.
- `sample.json`: made-up numbers (`"sample": true` shows a "Sample numbers" banner). `preview-desktop-mobile.png`: desktop + phone render.
- **Added 25 Nov (Ruggero):** ▸ on each source row opens its merchants (Amazon: tracking IDs; Raptive has none); Clicks + EPC (= earnings ÷ affiliate clicks; clicks from our click log for the networks, Amazon's own report for Amazon; this month and the same days last month); "One merchant over time": pick a merchant (or click its name in the table) → affiliate clicks and earnings per week, last 13 weeks, two charts on one time axis (traffic = affiliate clicks, Ruggero 25 Nov).
- Data needed for that: per-merchant rows (`mtd[].children`) and weekly clicks + earnings per merchant (`merchants`) — network `account` = merchant in `rsg.revenue_period`; clicks from Umami `shop_click` (merchant name → network account mapping still to build).
- Sections: month so far (vs same days last month and last year), per-day pace, month end at this pace, pending / confirmed; day-by-day stacked by source (Amazon daily since 29 Nov, see below); by source table; last 13 months stacked; by page type (incl. "Not mapped yet"); data-through date per source.

Next (when Ruggero says go): build script reading `rsg.revenue_period` / `revenue_by_page_type` → JSON → page, served behind a login on rsgmedia; Amazon month-to-date = weeks loaded.

## Builder (25 Nov 2026)
- `build_dashboard.py` (copy on rsgmedia `~/revenue/dashboard/`, output `out/earnings.html`): reads `rsg.revenue_period`, `revenue_by_page_type`, `revenue_load_log` and Umami `shop_click`; read-only. `python3 build_dashboard.py template.html out/earnings.html [--json out/earnings.json]`.
- Month = month of yesterday (Amsterdam). Networks: orders through yesterday (or the day before their last load). Raptive: through its last loaded day; before its first loaded day = no data (null, never 0). Amazon: weeks fully inside the month vs the same number of weeks starting in the previous month; no last-year weeks (2025 files are monthly).
- Clicks: Umami `shop_click` merchant → network account via `CLICK_MAP` in the script (from `dfs/RUNBOOK.md` networks; Running Warehouse, Running Room, Pace Athletic have no earnings feed, so not mapped). Merchant clicks exist from 16 Nov 2026 → network EPC uses earnings from the same days. Amazon clicks/EPC from Amazon's report.
- First real run 25 Nov: Nov 1–24 $1,446 (Raptive $901 to 22 Nov, Amazon $383 = 3 weeks to 22 Nov, CJ $115, Rakuten $40, Awin $8, Impact $0).
- 25 Nov: Raptive reloaded Nov 2025 – Aug 2026 (Ruggero) so last year and the 13 months include Raptive (`~/revenue/raptive_backfill_2511.sh`, log `~/revenue/raptive-backfill-2511.log`).

## Merchant coverage (27 Nov 2026, Ruggero)
- **Listed merchants:** every account that earned this month so far, in **all** of last month, or in **all** of the same month last year, plus every merchant that got clicks this month. Zero this month but sales before → note under the name ("no sales this month · all of Oct: $X · Nov 2025: $Y").
- **Click → network mapping:** `CLICK_MAP` + `map_click()` (New Balance: US visitors → Impact `New Balance`, others → `New Balance EMEA`); `resolve()` matches the network's real account name once earnings exist. Added 27 Nov: Road Runner Sports (Impact), adidas AU (Awin), Running Room + MEC (AvantLink), Pace Athletic (Commission Factory).
- **AvantLink, Commission Factory:** in the builder already; until their loaders run (from Tue 1 Dec) they show clicks only ("earnings not loaded yet"), never $0, and stay out of the charts.
- **"Not loaded" row:** clicked merchants with no earnings source at all: Running Warehouse (all countries), Amazon UK / DE / CA, raw links (`amzn.to`, network domains). Amazon US clicks come from Amazon's own report, so Umami's Amazon US clicks are left out.
- Total clicks and EPC leave out rows without earnings data. Clicks count the live site only (staging left out since 27 Nov).
- Swapped in 27 Nov ~11:07 UTC; previous version on rsgmedia `~/revenue/dashboard/*.bak-20261127`, page `~/earnings-dash/index.html.bak-20261127`.

## Coverage dates and pace (27 Nov 2026, Ruggero)
- Header line = what each kind of source covers: "Networks to <d> · Raptive to <d> · Amazon US to <d>" (`month.through_by`). Raptive's API publishes each day 2–3 days late; Amazon is weekly.
- "Per day so far" and "Month end at this pace" = per source, this month's earnings ÷ the days that source covers (`days` on each row: day sources = 1st → their last day; Amazon US = 7 × weekly files in the month), summed. Clicks-only rows left out.
- Daily chart: a day up to yesterday where a source has not reported yet is hatched; its tooltip says "<source>: not in yet".
- Swapped in 27 Nov ~11:27 UTC; previous version `~/revenue/dashboard/*.bak-20261127b`.

## Amazon US by day (29 Nov 2026, Ruggero)
- Source: Associates Central → Reports → **Earnings** (https://affiliate-program.amazon.com/p/reporting/earnings). The daily table has **no download** (the "Download Reports" dialog only offers Linked Product / Category / Tracking ID / Top Sellers, and Linked Product came back empty), so Ruggero **pastes the table into the RSG chat every Wednesday** with "Last 30 days" (longer ranges fine). Days match the weekly Tracking-Id files exactly (2–8 and 16–22 Nov checked).
- Claude: `python3 -I analytics/amazon-reader/load_amazon_daily.py --from-paste raw.txt data-drops/amazon/daily <paste date>` → `data-drops/amazon/daily/amazon_daily_<first>_<last>_pasted-<date>.csv` (Mac, not in git), then `load_amazon_daily.py data-drops/amazon/daily > amazon_daily.sql` piped into Postgres on rsgmedia. Rows: `amazon_us`, grain `day`, tag `All` (page type `all_pages`), earnings by ship date; each day replaced, newer paste wins.
- Dashboard: Amazon US month so far, per-day pace, the day chart and "to <day>" in the header come from the day rows; tracking-ID rows under it stay on the weekly files (note on the row). Last month / last year only when those days are pasted too; otherwise the header compares like for like ("… only; no Amazon US data for those days"). Page types keep Amazon on its weekly files.
- First paste 30 Oct – 27 Nov. Swapped in 29 Nov ~09:57 CET; previous version `~/revenue/dashboard/*.bak-20261129`, page `~/earnings-dash/index.html.bak-20261129`.
- 1 Dec: 2026 pasted in three pages (Earnings table pages by 100 rows) + 28 Oct – 29 Nov → 1 Jan – 29 Nov 2026 loaded, 331 days; months match the monthly Tracking-ID files to the cent (July short by the two missing days). 20–21 Jul (page 3 had started at 22 Jul) added from a re-paste of 20 Jul – 27 Oct the same day (98 overlapping days identical): **2026 complete, 333 days, every month Jan–Oct equal to the monthly files**. All of 2025 pasted the same day (4 pages, newest first; 365 days, $15,009.55, no gaps). **Day rows now cover 1 Jan 2025 – 29 Nov 2026 (698 days); all 22 months equal the monthly Tracking-ID files exactly.** Last month and last year compare for Amazon too. Bonuses ($3 on 2025-09-07, 2025-11-07, 2026-02-12) stay outside `earnings`, as in the monthly files. Feb 12 carries a $3 bonus, outside `earnings` (same as the monthly files).
- When pasting more than 100 days: each page is one paste; check the first and last date of every page so no day falls between pages.

## Amazon UK product links (3 Dec 2026)
- `NO_SOURCE` maps the new Umami merchant `Amazon product UK` to "Amazon UK" (Not loaded row), like `Amazon search UK`. Copied to rsgmedia `~/revenue/dashboard/` 3 Dec (backup `build_dashboard.py.bak-20261203`). Test: `../amazon-uk-2026-12-03/README.md`.

## Partnerize / SportsShoes (3 Dec 2026)
- Source `partnerize` (label Partnerize) added to `NETS`, `LABEL`, `ORDER`; `CLICK_MAP` `SportsShoes` → (`partnerize`, `SportsShoes`). Earnings from `partnerize_load.py` (`../README.md` "Partnerize"). Pending counts until rejected; historically ~1 in 4 items was approved, so treat pending SportsShoes as maybe.
- Backups on rsgmedia `~/revenue/*.bak-20261203p` (`run_daily.sh`, `schema.sql`, `.env`, `dashboard/build_dashboard.py`). Undo: restore those, `DELETE FROM rsg.revenue_period WHERE source='partnerize'`.
