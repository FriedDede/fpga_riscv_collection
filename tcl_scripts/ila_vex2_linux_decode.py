#!/usr/bin/env python3
# Copyright 2026 Politecnico di Milano.
# Solderpad Hardware License, Version 0.51, see LICENSE for details.
#
# Decodes the stall watchdog ILA capture of vex2_linux_cd_wrapper (tcl_scripts/ila_vex2_linux.tcl,
# write_hw_ila_data -csv_file) into one line per stored sample: cycle, hart status, AXI handshakes, then
# the AXI transactions still outstanding at the end of the capture (the stuck ones), per port and id.
# Field layout as the ila_* signals of vex2_linux_cd_wrapper.
# Usage: ila_vex2_linux_decode.py <capture.csv> [--all | --commits]
#        --all: every sample, --commits: also the samples where a hart commits (trap mode capture: the
#        commit trace of both harts)
# Author: Andrea Motta

import csv
import sys

# name: [(field, width)] from MSB to LSB
LAYOUT = {
    'ila_hart0':  [('pc', 32), ('commit', 1), ('wfi', 1), ('trap', 1), ('tint', 1), ('cause', 4),
                   ('frozen', 1), ('busy', 1), ('reason', 4)],
    'ila_mem_ar': [('valid', 1), ('ready', 1), ('id', 8), ('addr', 32), ('len', 8)],
    'ila_mem_w':  [('valid', 1), ('ready', 1), ('last', 1)],
    'ila_mem_r':  [('valid', 1), ('ready', 1), ('id', 8), ('last', 1), ('resp', 2)],
    'ila_mem_b':  [('valid', 1), ('ready', 1), ('id', 8), ('resp', 2)],
    'ila_io_w':   [('valid', 1), ('ready', 1), ('last', 1), ('strb', 8), ('data', 64)],
    'ila_io_r':   [('valid', 1), ('ready', 1), ('id', 8), ('last', 1), ('resp', 2), ('data', 64)],
}
LAYOUT['ila_hart1']  = LAYOUT['ila_hart0']
LAYOUT['ila_mem_aw'] = LAYOUT['ila_mem_ar']
LAYOUT['ila_io_ar']  = LAYOUT['ila_mem_ar']
LAYOUT['ila_io_aw']  = LAYOUT['ila_mem_ar']
LAYOUT['ila_io_b']   = LAYOUT['ila_mem_b']

TRAP_REASON = {0: 'INT', 1: 'PRIV_RET', 2: 'FENCE_I', 3: 'TRIGGER', 4: 'REDO', 5: 'NEXT', 6: 'SFENCE_VMA',
               7: 'MMU_REFILL', 8: 'WFI', 9: 'HFENCE_GMA', 10: 'SMMU_REFILL'}


def split(value, layout):
    out, pos = {}, sum(w for _, w in layout)
    for name, w in layout:
        pos -= w
        out[name] = (value >> pos) & ((1 << w) - 1)
    return out


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__ or 'usage: ila_vex2_linux_decode.py <capture.csv> [--all]')
    show_all = '--all' in sys.argv
    show_commits = '--commits' in sys.argv
    with open(sys.argv[1]) as f:
        rows = list(csv.reader(f))
    header = rows[0]
    # columns: probe name -> index, matched by the ila_* suffix of the net name
    col = {}
    for i, h in enumerate(header):
        base = h.split('/')[-1].split('[')[0].strip()
        for key in list(LAYOUT) + ['ila_cycle', 'ila_wd', 'ila_trig', 'ila_store']:
            if base.endswith(key):
                col[key] = i
    missing = [k for k in list(LAYOUT) + ['ila_cycle', 'ila_wd'] if k not in col]
    if missing:
        sys.exit(f'probes not found in the csv header: {missing}\nheader: {header}')
    data = [r for r in rows[1:] if r and r[0].strip().isdigit()]   # skip the radix row

    outstanding = {}   # (port, 'r'/'w', id) -> list of (cycle, addr, len)
    w_beats = {'mem': 0, 'io': 0}
    first = int(data[0][col['ila_cycle']], 16) if data else 0
    for r in data:
        v = {k: int(r[i], 16) for k, i in col.items() if k not in ('ila_trig', 'ila_store')}
        trig = r[2].strip() == '1'
        cyc = v['ila_cycle']
        events = []
        for port in ('mem', 'io'):
            ar = split(v[f'ila_{port}_ar'], LAYOUT['ila_mem_ar'])
            aw = split(v[f'ila_{port}_aw'], LAYOUT['ila_mem_ar'])
            w = split(v[f'ila_{port}_w'], LAYOUT[f'ila_{port}_w'])
            rr = split(v[f'ila_{port}_r'], LAYOUT[f'ila_{port}_r'])
            b = split(v[f'ila_{port}_b'], LAYOUT['ila_mem_b'])
            if ar['valid'] and ar['ready']:
                outstanding.setdefault((port, 'r', ar['id']), []).append((cyc, ar['addr'], ar['len']))
                events.append(f"{port}.AR id={ar['id']:02x} a={ar['addr']:08x} len={ar['len']}")
            elif ar['valid']:
                events.append(f"{port}.ar(wait) a={ar['addr']:08x}")
            if aw['valid'] and aw['ready']:
                outstanding.setdefault((port, 'w', aw['id']), []).append((cyc, aw['addr'], aw['len']))
                events.append(f"{port}.AW id={aw['id']:02x} a={aw['addr']:08x} len={aw['len']}")
            elif aw['valid']:
                events.append(f"{port}.aw(wait) a={aw['addr']:08x}")
            if w['valid'] and w['ready']:
                w_beats[port] += 1
                d = f" d={w['data']:016x} s={w['strb']:02x}" if port == 'io' else ''
                events.append(f"{port}.W{' last' if w['last'] else ''}{d}")
            elif w['valid']:
                events.append(f"{port}.w(wait)")
            if rr['valid'] and rr['ready']:
                if rr['last']:
                    q = outstanding.get((port, 'r', rr['id']))
                    if q:
                        q.pop(0)
                d = f" d={rr['data']:016x}" if port == 'io' else ''
                events.append(f"{port}.R id={rr['id']:02x}{' last' if rr['last'] else ''} resp={rr['resp']}{d}")
            elif rr['valid']:
                events.append(f"{port}.r(wait) id={rr['id']:02x}")
            if b['valid'] and b['ready']:
                q = outstanding.get((port, 'w', b['id']))
                if q:
                    q.pop(0)
                events.append(f"{port}.B id={b['id']:02x} resp={b['resp']}")
            elif b['valid']:
                events.append(f"{port}.b(wait) id={b['id']:02x}")
        harts, committed = [], False
        for h in (0, 1):
            s = split(v[f'ila_hart{h}'], LAYOUT['ila_hart0'])
            committed |= bool(s['commit'] or s['trap'])
            flags = ''.join(c for c, k in (('C', 'commit'), ('W', 'wfi'), ('F', 'frozen'), ('B', 'busy')) if s[k])
            t = f" TRAP{'i' if s['tint'] else ''}{s['cause']}" if s['trap'] else ''
            rsn = f"/{TRAP_REASON.get(s['reason'], s['reason'])}" if s['busy'] else ''
            harts.append(f"h{h} {s['pc']:08x} {flags:<4}{rsn}{t}")
        if events or show_all or v['ila_wd'] or (show_commits and committed):
            wd = f" WD={v['ila_wd']:b}" if v['ila_wd'] else ''
            print(f"{cyc - first:>10}{'*' if trig else ' '}| {' | '.join(harts)} |{wd} {'  '.join(events)}")

    print('\nOutstanding at the end of the capture (issued inside the window, no response seen):')
    for (port, kind, i), q in sorted(outstanding.items()):
        for cyc, addr, ln in q:
            print(f"  {port} {'read ' if kind == 'r' else 'write'} id={i:02x} addr={addr:08x} len={ln} "
                  f"issued at {cyc - first}")


if __name__ == '__main__':
    main()
