#!/usr/bin/env python3
"""Partnerize publisher API (conversions) -> SQL on stdout (pipe into psql as umami). Stdlib only.

Every conversion item is kept in rsg.partnerize_item (upsert by Partnerize item id, nothing deleted; raw conversion JSON kept);
Partnerize's rows in rsg.revenue_period are then rebuilt from it: day = conversion_time (UTC, Partnerize report times),
account = campaign (SportsShoes), tag = publisher_reference (our sub-ID <post>-<box>-<cc>, '' = none),
amounts in the conversion currency (GBP) with the ECB rate.
Item status pending -> commission_pending, approved -> commission_confirmed, rejected -> commission_reversed (negative, not in earnings).
Built 3 Dec 2026 (account pz-rsgmedia; SportsShoes UK live 1 Dec, first sale 2 Dec).

env: PARTNERIZE_APP_KEY, PARTNERIZE_USER_KEY, PARTNERIZE_PUBLISHER_ID (_private/partnerize.txt)
usage: partnerize_load.py            last 90 days (daily)
       partnerize_load.py backfill   last 3 years
"""
import os, sys, json, time, base64, urllib.request, urllib.parse, datetime as dt

APP, USER, PUB = os.environ['PARTNERIZE_APP_KEY'], os.environ['PARTNERIZE_USER_KEY'], os.environ['PARTNERIZE_PUBLISHER_ID']
API = f'https://api.partnerize.com/reporting/report_publisher/publisher/{PUB}/conversion.json'
AUTH = 'Basic ' + base64.b64encode(f'{APP}:{USER}'.encode()).decode()
NAMES = {'www.sportsshoes.com': 'SportsShoes'}   # campaign_title -> account name on the dashboard
PAGE = 300

def get(params):
    url = API + '?' + urllib.parse.urlencode(params)
    for attempt in range(4):
        try:
            return json.load(urllib.request.urlopen(urllib.request.Request(url, headers={'Authorization': AUTH, 'Accept': 'application/json'}), timeout=120))
        except Exception as ex:
            if attempt == 3: raise SystemExit(f'Partnerize error {params}: {str(ex)}')
            time.sleep(20 * (attempt + 1))

def q(v):
    if v in (None, ''): return 'NULL'
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, (int, float)): return repr(v)
    return "'" + str(v).replace("'", "''") + "'"

COLS = ['item_id', 'conversion_id', 'campaign_id', 'merchant', 'status', 'item_value', 'commission', 'quantity', 'currency',
        'sku', 'category', 'voucher_code', 'publisher_reference', 'country', 'device', 'clicked_at', 'converted_at',
        'last_modified', 'raw']

def main(argv):
    today = dt.date.today()
    a = today - dt.timedelta(days=3 * 365 if argv[:1] == ['backfill'] else 90)
    first, out, n = a, ['BEGIN;'], 0
    while a <= today:
        b = min(a + dt.timedelta(days=30), today)
        offset, got = 0, 0
        while True:
            r = get({'start_date': a.isoformat(), 'end_date': (b + dt.timedelta(days=1)).isoformat(), 'limit': PAGE, 'offset': offset})
            if 'conversions' not in r: raise SystemExit(f'Partnerize unexpected reply {a}: {str(r)[:200]}')
            convs = [c['conversion_data'] for c in r['conversions']]
            for c in convs:
                t = c['conversion_time']
                if not (a.isoformat() <= t[:10] <= b.isoformat()): continue   # end_date is exclusive-ish; keep each day once
                for it in c.get('conversion_items') or []:
                    vc = next((v.get('voucher_code') for v in it.get('voucher_codes') or [] if v.get('voucher_code')), None)
                    vals = [it['conversion_item_id'], c['conversion_id'], c.get('campaign_id'),
                            NAMES.get(c.get('campaign_title'), c.get('campaign_title')), it.get('item_status'),
                            it.get('item_value'), it.get('item_publisher_commission'), it.get('quantity'), c.get('currency'),
                            it.get('sku'), it.get('category'), vc, c.get('publisher_reference') or '', c.get('country'),
                            c.get('ref_device'), (c.get('click') or {}).get('set_time'), t,
                            it.get('last_update') or c.get('last_modified'), json.dumps(c)]
                    out.append('INSERT INTO rsg.partnerize_item (' + ','.join(COLS) + ') VALUES (' + ','.join(q(v) for v in vals) +
                               ') ON CONFLICT (item_id) DO UPDATE SET ' + ','.join(f'{k}=EXCLUDED.{k}' for k in COLS[1:]) + ', loaded_at=now();')
                    n += 1
            got += len(convs)
            if len(convs) < PAGE: break
            offset += PAGE
        print(f'{a}..{b}: {got} conversions', file=sys.stderr)
        a = b + dt.timedelta(days=1)
    out.append("""DELETE FROM rsg.revenue_period WHERE source='partnerize';
INSERT INTO rsg.revenue_period (source,account,grain,period_start,period_end,date_basis,tag,page,
  items_ordered,ordered_revenue,commission_pending,commission_confirmed,commission_reversed,earnings,currency,usd_rate,load_ref)
SELECT 'partnerize', merchant, 'day', d, d, 'order', coalesce(publisher_reference,''), '',
  coalesce(sum(quantity) FILTER (WHERE status <> 'rejected'),0),
  sum(item_value) FILTER (WHERE status <> 'rejected'),
  coalesce(sum(commission) FILTER (WHERE status = 'pending'),0),
  coalesce(sum(commission) FILTER (WHERE status = 'approved'),0),
  -coalesce(sum(commission) FILTER (WHERE status = 'rejected'),0),
  coalesce(sum(commission) FILTER (WHERE status <> 'rejected'),0),
  min(currency), rsg.usd_rate(min(currency), d),
  'partnerize api ' || to_char(max(loaded_at) AT TIME ZONE 'UTC','YYYY-MM-DD HH24:MI')
FROM (SELECT *, converted_at::date d FROM rsg.partnerize_item) t
GROUP BY merchant, d, coalesce(publisher_reference,'');
INSERT INTO rsg.revenue_load_log (source, window_from, window_to, records) VALUES ('partnerize', %s, %s, %d);
COMMIT;""" % (q(first.isoformat()), q(today.isoformat()), n))
    print('\n'.join(out)); print(f'{n} items', file=sys.stderr)

if __name__ == '__main__':
    main(sys.argv[1:])
