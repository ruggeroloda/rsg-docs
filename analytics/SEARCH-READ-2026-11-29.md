# Search traffic read — 29 Nov 2026

_Claude, 29 Nov 2026, asked by Ruggero ("what's happening to our search traffic?"). Data: `rsg.gsc_page_day` / `gsc_country_day` / `gsc_page_country_day` / `gsc_query_day` (to 26 Nov), Umami humans (to 28 Nov), GA4 `ga4_site_day` (to 22 Nov), Bing `GetRankAndTrafficStats` (to 27 Nov, ad hoc)._

## Answer
Real Google clicks are flat over November and the Black Friday lift has the same shape as 2025. The November core update (from 10 Nov, not marked complete on 29 Nov) is moving the mix: reviews up, comparisons down; site total ≈ unchanged. Search Console impressions, CTR and position are unusable from 19 Nov (bot impressions). Year on year −63 %.

## Google clicks per day (Search Console; 31 Oct – 5 Nov UK bot days left out)
| Window | 2026 | Same dates 2025 |
|---|---|---|
| 26 Oct – 9 Nov | 1,796 | 5,079 |
| 10–19 Nov | 1,577 (−12 %) | 4,695 (−8 %) |
| 20–26 Nov | 1,830 (+2 %) | 5,008 (−1 %) |

| Group (URL rule) | Before | 20–26 Nov | Change | 2025 same windows |
|---|---|---|---|---|
| Reviews (`/reviews/`, not `-vs-`) | 649 | 922 | +42 % | −10 % |
| Comparisons (`-vs-`) | 683 | 484 | −29 % | +17 % |
| Lists, home, articles (rest) | 464 | 424 | −9 % | −11 % |

- Review gain is US/GB/CA/AU, at about the same position; winners are current-model reviews (Vomero Plus, Adrenaline GTS 25, Nimbus 28, Adios Pro 4, Vomero 18, Hyperion 3).
- Comparisons: no rebound after the −28 % from 16 Nov (`STATS-READ-2026-11-24.md`). Closes the roadmap check of ~27 Nov.
- Umami (humans) Google visits: ~1,680/day 17–20 Nov → ~2,080 22–26 Nov → 2,645 on 27 Nov (outage day not visible) → 2,408 on 28 Nov. Direct doubled from 24 Nov = deals emails.

## Search Console impressions: bot flood from 19 Nov
`/top/best-running-shoes-right-now/`: ~4,700 → ~1.9M impressions/day from 19 Nov, query "best running shoes", position ~10, phones in Europe (IT, ES, AT, DE, RO…), ~15 clicks/day. Site impressions ~180k → 2.2M/day, CTR 0.09 %. `/guide/` (301 since 20 Nov) also ~50k/day, 0 clicks. Impression/CTR/position flags in `rsg.flag` are wrong from 19 Nov. **Proposal (Ruggero to OK):** leave that query/page out of impressions in the metrics layer, so the 1–7 Dec baseline is clean.

## Bing and AI
- Bing clicks/week: 528 (w/c 26 Oct) → 562 → 646 → 688 → 594 in 5 days (23–27 Nov); −58 % year on year; ~110 human visits/day. Bing fell with Google in May–June 2026 (1,196 → 694/week): that step was not Google-only.
- AI referrals (ChatGPT, Perplexity, Claude, Gemini, Copilot): 0–7 human visits/day.

## Long trend
GA4 Organic Search sessions/day: ~30k (Aug 2023) → 6,448 (Nov 2025) → 2,404 (1–22 Nov 2026).

## Watch
- 2 Dec: last year clicks fell ~30 % overnight (5,257 → 3,630) and stayed down; don't read the first December week as the update's verdict.
- Core update completion, then a week; the 8 Dec read fits.
