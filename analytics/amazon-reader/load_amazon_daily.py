#!/usr/bin/env python3
"""Amazon US daily totals (pasted from Associates Central -> Reports -> Earnings) -> SQL for rsg.revenue_period.

Amazon has no download for the daily table (29 Nov 2026), so Ruggero pastes it into the chat (Date range
"Last 30 days" or longer). Claude turns the paste into a CSV with --from-paste and loads it.

Files (Mac, not in git): data-drops/amazon/daily/amazon_daily_<first>_<last>_pasted-<YYYY-MM-DD>.csv
Rows: source amazon_us, account pimeagi-20, grain day, date_basis amazon (clicks/orders by order date,
earnings by ship date), tag 'All' (no tracking-ID split in this table; page types stay on the weekly files).
Days are replaced one by one; files are applied in paste-date order, so a newer paste wins for the days
it covers and older pastes still supply the days it does not.

usage:
  python3 -I load_amazon_daily.py --from-paste raw.txt <data-drops/amazon/daily dir> <pasted YYYY-MM-DD>   -> writes the CSV
  python3 -I load_amazon_daily.py <data-drops/amazon/daily dir> [file-name filter] > amazon_daily.sql
"""
import sys, os, re, csv, glob

COLS = ['date', 'clicks', 'items_ordered', 'ordered_revenue', 'items_shipped', 'items_returned', 'total_revenue', 'total_earnings', 'bonus']
NAME = re.compile(r'amazon_daily_(\d{4}-\d{2}-\d{2})_(\d{4}-\d{2}-\d{2})_pasted-(\d{4}-\d{2}-\d{2})\.csv$')

def num(s):
    s = s.replace('$', '').replace(',', '').replace('%', '').strip()
    return float(s)

def from_paste(raw, outdir, pasted):
    """Paste of the Earnings table: header, then per day the date followed by 9 values
    (Clicks, Items Ordered, Conversion %, Ordered Revenue, Items Shipped, Items Returned, Total Revenue, Total Earnings, Bonus)."""
    toks = [t for t in re.split(r'[\t\n\r]+', open(raw).read()) if t.strip()]
    rows, i = [], 0
    while i < len(toks):
        t = toks[i].strip()
        if re.fullmatch(r'\d{4}-\d{2}-\d{2}', t):
            v = [x.strip() for x in toks[i + 1:i + 10]]
            if len(v) < 9: raise SystemExit(f'incomplete row for {t}')
            c, io, _conv, orev, ish, iret, trev, te, bon = v
            rows.append([t, int(num(c)), int(num(io)), num(orev), int(num(ish)), int(num(iret)), num(trev), num(te), num(bon)])
            i += 10
        else:
            i += 1
    if not rows: raise SystemExit('no dated rows found')
    rows.sort()
    if len({r[0] for r in rows}) != len(rows): raise SystemExit('a date appears twice')
    out = os.path.join(outdir, f'amazon_daily_{rows[0][0]}_{rows[-1][0]}_pasted-{pasted}.csv')
    with open(out, 'w', newline='') as f:
        w = csv.writer(f); w.writerow(COLS)
        for r in rows: w.writerow([r[0]] + [('%.2f' % x) if isinstance(x, float) else x for x in r[1:]])
    print(f'{out}: {len(rows)} days, {sum(r[1] for r in rows)} clicks, ${sum(r[7] for r in rows):.2f}', file=sys.stderr)

def q(v): return 'NULL' if v is None else ("'" + str(v).replace("'", "''") + "'" if isinstance(v, str) else repr(v))

def load(d, flt=''):
    files = []
    for p in glob.glob(os.path.join(d, '*.csv')):
        m = NAME.search(os.path.basename(p))
        if m and flt in os.path.basename(p): files.append((m.group(3), os.path.basename(p), p))
    if not files: raise SystemExit('no amazon_daily_*_pasted-*.csv files')
    print('BEGIN;')
    for pasted, name, p in sorted(files):
        rows = list(csv.DictReader(open(p)))
        for r in rows:
            if num(r['bonus']) != 0: print(f'note {name} {r["date"]}: bonus {r["bonus"]} not in earnings', file=sys.stderr)
            print(f"DELETE FROM rsg.revenue_period WHERE source='amazon_us' AND grain='day' AND period_start={q(r['date'])};")
            vals = ['amazon_us', 'pimeagi-20', 'day', r['date'], r['date'], 'amazon', 'All', '',
                    int(r['clicks']), int(r['items_ordered']), int(r['items_shipped']), int(r['items_returned']),
                    num(r['ordered_revenue']), num(r['total_revenue']), num(r['total_earnings']), 'USD', 1, name]
            print('INSERT INTO rsg.revenue_period (source,account,grain,period_start,period_end,date_basis,tag,page,'
                  'clicks,items_ordered,items_shipped,items_returned,ordered_revenue,shipped_revenue,earnings,currency,usd_rate,load_ref) VALUES ('
                  + ','.join(q(v) for v in vals) + ');')
        print(f'ok   {name}: {len(rows)} days, {sum(int(r["clicks"]) for r in rows)} clicks, '
              f'${sum(num(r["total_earnings"]) for r in rows):.2f}', file=sys.stderr)
    print('COMMIT;')

if __name__ == '__main__':
    a = sys.argv[1:]
    if a and a[0] == '--from-paste': from_paste(a[1], a[2], a[3])
    else: load(a[0], a[1] if len(a) > 1 else '')
