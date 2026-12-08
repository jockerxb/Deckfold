"""把 E.svg 拆成 Icon Composer 图层，生成 design/icons/AppIcon.icon。
E.svg 的图标本体在 100..924（824 见方）；.icon 的画布整张 1024 都是本体，所以坐标统一换算。"""
import json, os, sys
S = 1024 / 824
def t(v): return round((v - 100) * S, 2)
def k(v): return round(v * S, 2)
TILES = [('#FF6B5E','#F03A2E'),('#FFB340','#FF8A00'),('#FFD84D','#F7B500'),('#5EDC7B','#28B84C'),('#4FD3E8','#1AA6C8'),
         ('#4C9BFF','#1667F0'),('#8E7BFF','#5B45E0'),('#E57BFF','#B23BE0'),('#FF7BAE','#F0357B')]
def svg(defs, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><defs>{defs}</defs>{body}</svg>\n'
def grad(i, a, b): return f'<linearGradient id="{i}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'
def rect(x, y, w, h, r, fill, op=1): return f'<rect x="{t(x)}" y="{t(y)}" width="{k(w)}" height="{k(h)}" rx="{k(r)}" fill="{fill}" fill-opacity="{op}"/>'
out = sys.argv[1] if len(sys.argv) > 1 else 'design/icons/AppIcon.icon'
A = os.path.join(out, 'Assets'); os.makedirs(A, exist_ok=True)
files = {
    'pages.svg': svg('', rect(-30, 268, 220, 400, 70, '#fff') + rect(834, 268, 220, 400, 70, '#fff')),
    'card.svg': svg(grad('card', '#FFFFFF', '#EAF3F5'), rect(232, 208, 560, 520, 104, 'url(#card)')),
    'apps.svg': svg(''.join(grad(f'c{i}', *c) for i, c in enumerate(TILES)),
                    ''.join(rect(308 + i % 3 * 144, 264 + i // 3 * 144, 120, 120, 36, f'url(#c{i})') for i in range(9))),
    'dots.svg': svg('', ''.join(f'<circle cx="{t(512 + (j - 1) * 76)}" cy="{t(812)}" r="{k(r)}" fill="#fff" fill-opacity="{o}"/>'
                                for j, (o, r) in enumerate(((.45, 19), (1, 24), (.45, 19))))),
}
for n, s in files.items(): open(os.path.join(A, n), 'w').write(s)
def c(h): return 'extended-srgb:' + ','.join(f'{int(h[i:i+2], 16) / 255:.5f}' for i in (1, 3, 5)) + ',1.00000'
doc = {
    'fill': {'linear-gradient': [c('#3FD6C0'), c('#0E7FA8')]},
    'groups': [  # 排在前面的在上层
        {'name': 'Apps', 'layers': [{'name': 'Dots', 'image-name': 'dots.svg', 'glass': False},
                                    {'name': 'Tiles', 'image-name': 'apps.svg', 'glass': False}],
         'shadow': {'kind': 'neutral', 'opacity': 0.3}},
        {'name': 'Card', 'layers': [{'name': 'Card', 'image-name': 'card.svg', 'glass': True}],
         'shadow': {'kind': 'neutral', 'opacity': 0.4}, 'translucency': {'enabled': True, 'value': 0.2}},
        {'name': 'Pages', 'layers': [{'name': 'Pages', 'image-name': 'pages.svg', 'glass': True, 'opacity': 0.4}]},
    ],
    'supported-platforms': {'squares': ['macOS']},
}
json.dump(doc, open(os.path.join(out, 'icon.json'), 'w'), indent=2, ensure_ascii=False)
print('ok', out)
