-- Revenue data (database umami, schema rsg). 23 Nov 2026, plan: analytics/REVENUE-DATA-2026-11-23.md
-- Money in US dollars (Ruggero 23 Nov: $ everywhere, he is paid in $); original currency kept.
-- Safe to re-run: creates what is missing, replaces the view and the tag map.

CREATE TABLE IF NOT EXISTS rsg.revenue_period (
  source        text    NOT NULL,             -- amazon_us | cj | awin | rakuten | avantlink | impact | raptive
  account       text    NOT NULL,             -- store / publisher id (Amazon: pimeagi-20 store)
  grain         text    NOT NULL CHECK (grain IN ('day','week','month','other')),  -- never sum across grains
                                              -- amazon_us day rows (29 Nov 2026) = site totals, tag 'All'
  period_start  date    NOT NULL,
  period_end    date    NOT NULL,             -- inclusive; = period_start for daily sources
  date_basis    text    NOT NULL,             -- order | booking | amazon (Amazon summary: clicks/orders by order date, earnings by ship date)
  tag           text    NOT NULL,             -- tracking ID / sub-ID; Amazon 'Other' = tags hidden under ~4 items
  page          text    NOT NULL DEFAULT '',  -- URL path when the source passes it, '' otherwise
  clicks        int,
  items_ordered int,                          -- NULL = hidden by the source ('-'), not zero
  items_shipped int,
  items_returned int,
  ordered_revenue  numeric(12,2),             -- shop revenue, original currency
  shipped_revenue  numeric(12,2),
  returned_revenue numeric(12,2),
  commission_pending   numeric(12,2),         -- networks; Amazon leaves these NULL
  commission_confirmed numeric(12,2),
  commission_reversed  numeric(12,2),
  earnings      numeric(12,2),                -- what we are paid for the row, original currency (Amazon: Total Earnings)
  currency      text    NOT NULL DEFAULT 'USD',
  usd_rate      numeric(12,6) NOT NULL DEFAULT 1, -- USD per 1 unit of currency (ECB rate of the day for non-USD)
  earnings_usd  numeric(12,2) GENERATED ALWAYS AS (round(earnings * usd_rate, 2)) STORED,
  load_ref      text    NOT NULL,             -- file name or API pull id
  loaded_at     timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (source, account, grain, period_start, period_end, date_basis, tag, page)
);
CREATE INDEX IF NOT EXISTS revenue_period_start ON rsg.revenue_period (period_start);

-- CJ: one row per commission (corrections/returns are their own rows, original=false, negative amounts).
CREATE TABLE IF NOT EXISTS rsg.cj_commission (
  commission_id text PRIMARY KEY, action_tracker text, action_type text, action_status text,  -- new / extended = pending; locked / closed = confirmed
  advertiser_id text, advertiser text, event_at timestamptz, posting_at timestamptz, locking_at timestamptz,
  original boolean, original_action_id text, order_id text, correction_reason text,
  sale_usd numeric(12,2), commission_usd numeric(12,3), sub_id text, website_id text, website text,
  click_at timestamptz, country text, loaded_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX IF NOT EXISTS cj_commission_event ON rsg.cj_commission (event_at);

-- Rakuten: one row per Signature Orders report line (an order can have several SKU lines; discounts/returns are negative lines).
-- The report has no row id: rows are replaced per transaction-date window by the loader.
CREATE TABLE IF NOT EXISTS rsg.rakuten_order (
  mid text, advertiser text, order_id text, transaction_at timestamptz NOT NULL, sku text,
  sales_usd numeric(12,2), items int, commission_usd numeric(12,3), process_at timestamptz, u1 text,
  loaded_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX IF NOT EXISTS rakuten_order_tx ON rsg.rakuten_order (transaction_at);

-- ECB euro reference rates (units of currency per 1 EUR), daily since 1999; EUR = 1.
CREATE TABLE IF NOT EXISTS rsg.fx_ecb_day (day date NOT NULL, currency text NOT NULL, per_eur numeric(14,6) NOT NULL,
  PRIMARY KEY (day, currency));
-- US dollars per 1 unit of currency on a day (latest ECB rate on or before it; weekends/holidays take Friday's).
CREATE OR REPLACE FUNCTION rsg.usd_rate(cur text, d date) RETURNS numeric LANGUAGE sql STABLE AS $$
  SELECT CASE WHEN cur = 'USD' THEN 1 ELSE
    (SELECT u.per_eur / c.per_eur FROM rsg.fx_ecb_day u JOIN rsg.fx_ecb_day c ON c.day = u.day AND c.currency = cur
      WHERE u.currency = 'USD' AND u.day <= d ORDER BY u.day DESC LIMIT 1) END $$;

-- Awin: one row per transaction (status changes overwrite; nothing is deleted).
CREATE TABLE IF NOT EXISTS rsg.awin_transaction (
  id bigint PRIMARY KEY, advertiser_id int, advertiser text, status text,  -- pending / approved / declined / deleted
  sale_amount numeric(12,2), sale_currency text, commission_amount numeric(12,2), currency text,
  transaction_at timestamptz, validation_at timestamptz, click_at timestamptz, click_ref text,
  customer_country text, type text, decline_reason text, paid boolean, loaded_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX IF NOT EXISTS awin_transaction_tx ON rsg.awin_transaction (transaction_at);

-- Impact: one row per action (state changes overwrite; nothing is deleted). Amounts in the account currency (EUR).
CREATE TABLE IF NOT EXISTS rsg.impact_action (
  id text PRIMARY KEY, campaign_id int, campaign text, state text,  -- PENDING / APPROVED / REVERSED
  amount numeric(12,2), payout numeric(12,2), currency text, event_at timestamptz, locking_at timestamptz, cleared_at timestamptz,
  sub_id1 text, sub_id2 text, customer_country text, promo_code text, referring_domain text, loaded_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX IF NOT EXISTS impact_action_event ON rsg.impact_action (event_at);

-- Active offers (promotions, coupons) from joined advertisers; daily upsert, nothing deleted.
CREATE TABLE IF NOT EXISTS rsg.offer (
  source text NOT NULL, offer_id text NOT NULL,   -- Awin promotionId, CJ link-id, Rakuten: md5 of advertiser|text|code|start
  advertiser text, title text, description text, code text, type text,
  start_at timestamptz, end_at timestamptz, regions text, url text,   -- url = tracking link that credits our account
  terms text, first_seen timestamptz NOT NULL DEFAULT now(), last_seen timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (source, offer_id));

-- One row per loader run (API sources).
CREATE TABLE IF NOT EXISTS rsg.revenue_load_log (source text NOT NULL, loaded_at timestamptz NOT NULL DEFAULT now(),
  window_from timestamptz, window_to timestamptz, records int, PRIMARY KEY (source, loaded_at));

-- Which page type a tag / sub-ID stood for, and when. valid_to is exclusive; NULL = still valid.
-- Changes happen during a day: a period is mapped by its start date (Amazon: compare per tag only from 24 Nov 2026).
CREATE TABLE IF NOT EXISTS rsg.revenue_tag_map (
  source     text NOT NULL,
  tag        text NOT NULL,
  valid_from date NOT NULL,
  valid_to   date,
  page_type  text NOT NULL,   -- review old_review gps_review comparison top_list guide review_list home article shoe_finder other | untagged hidden offsite mixed
  note       text,
  PRIMARY KEY (source, tag, valid_from)
);

DELETE FROM rsg.revenue_tag_map WHERE source IN ('amazon_us','cj','rakuten','awin','impact');
INSERT INTO rsg.revenue_tag_map (source, tag, valid_from, valid_to, page_type, note) VALUES
-- always
 ('amazon_us','Other',            '2000-01-01', NULL,        'hidden',     'Amazon row for tags under ~4 items in the period'),
 ('amazon_us','pimeagi-20',       '2000-01-01', NULL,        'untagged',   'main store tag: old amzn.to links, no-offer fallback, links outside the site'),
 ('amazon_us','rsg-comp-20',      '2000-01-01', NULL,        'comparison', NULL),
 ('amazon_us','rsg-tube-20',      '2000-01-01', NULL,        'offsite',    'YouTube / old short links'),
 ('amazon_us','All',              '2000-01-01', NULL,        'all_pages',  'daily totals pasted from the Earnings page (29 Nov 2026): no tag split; page types come from the weekly files'),
-- scheme 1: old DFS, until 10 Nov 2026
 ('amazon_us','rsg-single-20',    '2000-01-01', '2026-11-10','review',     'road + training reviews, old and new (old DFS default)'),
 ('amazon_us','rsg-single-trail-20','2000-01-01', NULL,      'review',     'trail reviews (retired 10 Nov 2026)'),
 ('amazon_us','rsg-gps-single-20','2000-01-01', NULL,        'gps_review', NULL),
 ('amazon_us','rsg-gps-20',       '2000-01-01', NULL,        'gps_review', 'GPS sections in lists / old short links'),
 ('amazon_us','rsg-bestnew-20',   '2000-01-01', NULL,        'top_list',   NULL),
 ('amazon_us','rsg-bestasics-20', '2000-01-01', NULL,        'top_list',   'per-list tag (ACF override_amazon_tag)'),
 ('amazon_us','rsg-bestbrooks-20','2000-01-01', NULL,        'top_list',   'per-list tag'),
 ('amazon_us','rsg-bestheavy-20', '2000-01-01', NULL,        'top_list',   'per-list tag'),
 ('amazon_us','rsg-bestmizuno-20','2000-01-01', NULL,        'top_list',   'per-list tag'),
 ('amazon_us','rsg-bestnewbal-20','2000-01-01', NULL,        'top_list',   'per-list tag'),
 ('amazon_us','rsg-besttrail-20', '2000-01-01', NULL,        'top_list',   'per-list tag'),
 ('amazon_us','rsg-bestwmns-20',  '2000-01-01', NULL,        'top_list',   'per-list tag'),
 ('amazon_us','rsg-bestnike-20',  '2000-01-01', NULL,        'top_list',   'per-list tag (seen in reports, not in the theme scan)'),
 ('amazon_us','rsg-bestadidas-20','2000-01-01', NULL,        'top_list',   'per-list tag (seen in reports, not in the theme scan)'),
 ('amazon_us','rsg-bestsaucony-20','2000-01-01', NULL,       'top_list',   'per-list tag (seen in reports, not in the theme scan)'),
 ('amazon_us','rsg-bestrunshoe-20','2000-01-01', NULL,       'top_list',   'per-list tag (seen in reports, not in the theme scan)'),
 ('amazon_us','rsg-wizard-20',    '2000-01-01', NULL,        'shoe_finder',NULL),
 ('amazon_us','rsg-reviewlist-20','2000-01-01', NULL,        'review_list',NULL),
 ('amazon_us','rsg-bestof-20',    '2000-01-01', '2026-11-16','article',    'article shortcodes'),
 ('amazon_us','rsg-bestold-20',   '2000-01-01', NULL,        'article',    'A/B on post 16723'),
 ('amazon_us','rsg-overview-20',  '2000-01-01', NULL,        'article',    'old affiliate template'),
-- scheme 2: new DFS, 10-16 Nov 2026: every DFS box rsg-single-20 (comparisons keep rsg-comp-20)
 ('amazon_us','rsg-single-20',    '2026-11-10', '2026-11-16','mixed',      'all DFS boxes'),
-- scheme 3: per spot, 16 Nov 09:25 - 23 Nov 13:11 UTC
 ('amazon_us','rsg-single-20',    '2026-11-16', '2026-11-23','mixed',      'default: old reviews, GPS, articles'),
 ('amazon_us','rsg-revside-20',   '2026-11-16', '2026-11-23','review',     'sidebar price card'),
 ('amazon_us','rsg-revmob-20',    '2026-11-16', '2026-11-23','review',     'phone price block'),
 ('amazon_us','rsg-revbar-20',    '2026-11-16', '2026-11-23','review',     'sticky price bar'),
 ('amazon_us','rsg-revdrw-20',    '2026-11-16', '2026-11-23','review',     'price drawer'),
 ('amazon_us','rsg-revlow-20',    '2026-11-16', '2026-11-23','review',     'lower price list'),
 ('amazon_us','rsg-bestof-20',    '2026-11-16', '2026-11-23','mixed',      'lists, guides, home, related, text links'),
-- scheme 4: one tag per page type, from 23 Nov 13:11 UTC (analytics/amazon-tags-2026-11-23/PLAN.md part B)
 ('amazon_us','rsg-single-20',    '2026-11-23', NULL,        'review',     'new reviews (2023+ templates)'),
 ('amazon_us','rsg-single-old-20','2026-11-23', NULL,        'old_review', NULL),
 ('amazon_us','rsg-guide-20',     '2026-11-23', NULL,        'guide',      NULL),
 ('amazon_us','rsg-home-20',      '2026-11-23', NULL,        'home',       NULL),
 ('amazon_us','rsg-article-20',   '2026-11-23', NULL,        'article',    NULL),
 ('amazon_us','rsg-other-20',     '2026-11-23', NULL,        'other',      'search, archives, 404, pages'),
-- CJ: no sub-ID = untagged; sub-IDs since 10 Nov 2026 are <post id>-<spot>-<country> (page type via the post: to build)
 ('cj',       '',                 '2000-01-01', NULL,        'untagged',   'no sub-ID (all sales before 10 Nov 2026)'),
 ('rakuten',  '',                 '2000-01-01', NULL,        'untagged',   'no U1 (almost all sales before 10 Nov 2026)'),
 ('awin',     '',                 '2000-01-01', NULL,        'untagged',   'no clickRef'),
 ('impact',   '',                 '2000-01-01', NULL,        'untagged',   'no SubId1');

-- Report view: page type x period. Pick ONE grain when reading (weeks and months overlap).
-- Page type: from the tag (Amazon / networks); for rows that carry a page path (Raptive) from rsg.page_type_map
-- (latest Umami tag per path, paths end in '/'), else rsg.guess_page_type(path).
CREATE OR REPLACE VIEW rsg.revenue_by_page_type AS
WITH t AS (
  SELECT r.*, coalesce(m.page_type, pm.page_type,
                       CASE WHEN r.page <> '' THEN rsg.guess_page_type(pm_path) END) AS pt
  FROM (SELECT *, CASE WHEN page = '' OR right(page, 1) = '/' THEN page ELSE page || '/' END AS pm_path
        FROM rsg.revenue_period) r
  LEFT JOIN rsg.revenue_tag_map m
    ON m.source = r.source AND m.tag = r.tag
   AND r.period_start >= m.valid_from AND (m.valid_to IS NULL OR r.period_start < m.valid_to)
  LEFT JOIN rsg.page_type_map pm ON r.page <> '' AND pm.url_path = r.pm_path)
SELECT source, grain, period_start, period_end,
       coalesce(pt, 'unmapped') AS page_type,
       CASE WHEN pt IN ('review','old_review','gps_review') THEN 'reviews'
            WHEN pt = 'comparison' THEN 'comparisons'
            WHEN pt IN ('top_list','guide','review_list') THEN 'lists'
            WHEN pt IN ('untagged','hidden','all_pages') THEN pt
            WHEN pt IS NULL THEN 'unmapped'
            ELSE 'rest' END AS page_group,
       sum(clicks) AS clicks, sum(items_ordered) AS items_ordered,
       sum(earnings_usd) AS earnings_usd,
       round(sum(earnings_usd) / nullif(sum(clicks), 0), 3) AS usd_per_click
FROM t
GROUP BY 1,2,3,4,5,6;

-- Deals-email view (24 Nov 2026): offers worth putting in a deals email, one row per distinct offer.
-- Keep: still in the network's latest pull, not ended, end date <= 1 year ahead (drops "evergreen" fillers),
-- and (started in the last 60 days, or has a code ending within 30 days). Upcoming offers (start in the future) are kept, status 'upcoming'.
-- market = Awin's region list when it names countries, else the store country in the advertiser name (Nike UK -> GB), else US.
CREATE OR REPLACE VIEW rsg.deals_email_offer AS
WITH latest AS (SELECT source, max(last_seen) AS ls FROM rsg.offer GROUP BY 1),
o AS (
  SELECT f.*,
         CASE WHEN f.regions IS NOT NULL AND f.regions NOT IN ('', 'all') THEN f.regions
              WHEN f.advertiser ~ ' UK$' THEN 'GB'
              WHEN f.advertiser ~ ' (DE|IT|FR|ES|IE|AU|CA|NL)$' THEN substring(f.advertiser FROM ' ([A-Z]{2})$')
              ELSE 'US' END AS market
  FROM rsg.offer f JOIN latest l ON l.source = f.source AND f.last_seen >= l.ls - interval '1 hour')
SELECT DISTINCT ON (advertiser, title, coalesce(code, ''))
       market, source, advertiser, title, nullif(code, '') AS code, type, start_at, end_at,
       CASE WHEN start_at > now() THEN 'upcoming'
            WHEN end_at < now() + interval '3 days' THEN 'ending'
            WHEN start_at > now() - interval '7 days' THEN 'new'
            ELSE 'running' END AS status,
       url, terms, description, first_seen, offer_id
FROM o
WHERE (end_at IS NULL OR (end_at >= now() AND end_at <= now() + interval '1 year'))
  AND (start_at >= now() - interval '60 days'
       OR (coalesce(code, '') <> '' AND end_at <= now() + interval '30 days'))
ORDER BY advertiser, title, coalesce(code, ''), source, offer_id;

GRANT SELECT ON rsg.revenue_period, rsg.revenue_tag_map, rsg.revenue_by_page_type, rsg.cj_commission, rsg.rakuten_order, rsg.awin_transaction, rsg.impact_action, rsg.fx_ecb_day, rsg.offer, rsg.deals_email_offer, rsg.revenue_load_log TO rsg_analyst;

-- Raptive Creator API (24 Nov 2026): raptive_load.py, one API call per report per day. Days as Raptive reports them.
CREATE TABLE IF NOT EXISTS rsg.raptive_site_day (
  day date PRIMARY KEY, earnings numeric(12,2), pageviews int, sessions int,
  rpm numeric(10,2), rps numeric(10,2),                     -- rpm = dashboard "Page RPM" (per 1,000 views), rps = "RPM" (per 1,000 sessions)
  video_earnings numeric(12,2), video_impressions_per_pageview numeric(10,2),
  loaded_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE IF NOT EXISTS rsg.raptive_page_day (
  day date NOT NULL, page text NOT NULL,                    -- page = URL path as Raptive reports it
  earnings numeric(12,4), pageviews int, impressions int, rpm numeric(10,2), cpm numeric(10,2),
  viewability numeric(6,3), impressions_per_pageview numeric(10,2), author text,
  loaded_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (day, page));
CREATE TABLE IF NOT EXISTS rsg.raptive_breakdown_day (
  day date NOT NULL, kind text NOT NULL CHECK (kind IN ('device','ad_unit','video_player','country','traffic_source','category')),
  key text NOT NULL, sub text NOT NULL DEFAULT '',          -- ad_unit: sub = mobile/tablet/desktop/all; video_player: sub = player category
  earnings numeric(14,6), pageviews int, sessions int, impressions int, viewable_impressions int,
  rpm numeric(10,2), rps numeric(10,2), cpm numeric(10,2), viewability numeric(6,3), impressions_per_pageview numeric(10,2),
  loaded_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (day, kind, key, sub));
CREATE TABLE IF NOT EXISTS rsg.raptive_day_revision (     -- site totals of every load: does Raptive still change "final" days?
  day date NOT NULL, loaded_at timestamptz NOT NULL DEFAULT now(), earnings numeric(12,2), pageviews int, sessions int,
  PRIMARY KEY (day, loaded_at));
GRANT SELECT ON rsg.raptive_site_day, rsg.raptive_page_day, rsg.raptive_breakdown_day, rsg.raptive_day_revision TO rsg_analyst;

-- Commission Factory (Australia; 27 Nov 2026, cf_load.py): every transaction, upsert by CF id, raw JSON kept. Amounts in AUD.
CREATE TABLE IF NOT EXISTS rsg.cf_transaction (
  id bigint PRIMARY KEY, merchant_id int, merchant text, order_id text,
  status text, status2 text,                                   -- Pending / Approved / Void; Status2 e.g. Paid
  sale_value numeric(12,2), commission numeric(12,2), currency text, reported_sale_value numeric(12,2),
  unique_id text, customer_country text, tracking_method text, created_at timestamp, modified_at timestamp,
  raw jsonb, loaded_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX IF NOT EXISTS cf_transaction_created ON rsg.cf_transaction (created_at);

-- AvantLink Canada (27 Nov 2026, avantlink_load.py): report 8 commission detail, upsert by AvantLink transaction id. Amounts in CAD.
CREATE TABLE IF NOT EXISTS rsg.avantlink_commission (
  txn_id text PRIMARY KEY, merchant_id int, merchant text, website_id int, order_id text,
  amount numeric(12,2), base_commission numeric(12,2), incentive_commission numeric(12,2), total_commission numeric(12,2),
  currency text, status text, txn_type text, txn_at timestamp, last_click_at timestamp,
  tracking_code text, coupon_code text, item_count int, loaded_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX IF NOT EXISTS avantlink_commission_txn ON rsg.avantlink_commission (txn_at);
GRANT SELECT ON rsg.cf_transaction, rsg.avantlink_commission TO rsg_analyst;

-- Partnerize (3 Dec 2026, partnerize_load.py): one row per conversion item, upsert by Partnerize item id. SportsShoes UK, GBP.
CREATE TABLE IF NOT EXISTS rsg.partnerize_item (
  item_id text PRIMARY KEY, conversion_id text NOT NULL, campaign_id text, merchant text,
  status text,                                                  -- pending / approved / rejected
  item_value numeric(12,2), commission numeric(12,3), quantity int, currency text,
  sku text, category text, voucher_code text, publisher_reference text, country text, device text,
  clicked_at timestamp, converted_at timestamp, last_modified timestamp,
  raw jsonb, loaded_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX IF NOT EXISTS partnerize_item_converted ON rsg.partnerize_item (converted_at);
GRANT SELECT ON rsg.partnerize_item TO rsg_analyst;
