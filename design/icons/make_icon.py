"""渲染 E 方案的 Liquid Glass 风格图标。用法：python3 make_icon.py <输出目录>（需要 Pillow、numpy）"""
import sys, numpy as np
from PIL import Image, ImageFilter
N = 2048; U = N / 1024
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32); xx = (xx + .5) / U; yy = (yy + .5) / U
BODY = (100, 100, 824, 824, 258)     # 圆角按系统图标实测

def sdf(x, y, w, h, r, n=2.5):       # n>2 为连续曲率圆角
    qx = np.abs(xx - x - w / 2) - (w / 2 - r); qy = np.abs(yy - y - h / 2) - (h / 2 - r)
    px, py = np.maximum(qx, 0), np.maximum(qy, 0)
    return (px ** n + py ** n) ** (1 / n) + np.minimum(np.maximum(qx, qy), 0) - r
cov = lambda d: np.clip(.5 - d * U, 0, 1)
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
def blur(a, s):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(s * U)), np.float32) / 255
def vgrad(a, b, y, h):
    t = np.clip((yy - y) / h, 0, 1)[..., None]; return rgb(a) * (1 - t) + rgb(b) * t
def over(c, col, a): return c * (1 - a[..., None]) + col * a[..., None]
def rim(c, d, w, strength):          # 边缘高光：左上、右下亮
    gy, gx = np.gradient(d); l = np.hypot(gx, gy) + 1e-6
    k = np.abs((gx + 1.6 * gy) / l / 1.9) ** 1.5
    return over(c, np.ones(3, np.float32), np.clip(1 - np.abs(d + w / 2) / (w / 2), 0, 1) * cov(d) * k * strength)
def shadow(c, d, dy, s, o, col='#00303a'):
    m = np.roll(blur(cov(d), s), int(dy * U), 0); return over(c, rgb(col), m * o * (1 - cov(d)))
def glass(c, box, tint, a, dark, rimw=7, sh=.3):
    d = sdf(*box); c = shadow(c, d, 16, 22, sh); b = blur(c, 22)
    m = np.broadcast_to(rgb(tint), c.shape); c = over(c, b * (1 - a) + m * a, cov(d))
    return rim(c, d, rimw, .5 if dark else .95)

COL = [('#FF6A5C', '#FF3B30'), ('#FFB23E', '#FF9500'), ('#FFDC4A', '#FFC800'), ('#5FE07F', '#34C759'), ('#3CCFE6', '#0AA5C9'),
       ('#4FA3FF', '#0A7AFF'), ('#8B82FF', '#5E5CE6'), ('#DA7CFF', '#AF52DE'), ('#FF7099', '#FF2D55')]
def tile(c, x, y, s, r, pair, dark, o=1):
    d = sdf(x, y, s, s, r); a, b = pair
    c = shadow(c, d, 7, 9, .26 * o, '#000000' if dark else b); c = over(c, vgrad(a, b, y, s), cov(d) * o)
    return rim(c, d, 5, .55 * o)
def grid(c, cx, cy, s, g, r, dark, cols=range(3), pair=None, o=1):
    for i in range(9):
        if i % 3 in cols:
            c = tile(c, cx - 1.5 * s - g + (i % 3) * (s + g), cy - 1.5 * s - g + (i // 3) * (s + g), s, r, pair or COL[i], dark, o)
    return c
def dots(c, cy, dark):               # 当前页用胶囊，小尺寸也看得见
    for x, w, o in ((400, 34, .5), (462, 100, 1), (590, 34, .5)):
        c = over(c, np.ones(3, np.float32), cov(sdf(x, cy - 17, w, 34, 16.9, 2)) * o)
    return c
def bg(dark):
    c = vgrad('#1D3A40', '#0A171B', 100, 824) if dark else vgrad('#5FE9D2', '#0A8FC2', 100, 824)
    g = np.exp(-(((xx - 330) / 420) ** 2 + ((yy - 150) / 330) ** 2))
    return over(c, rgb('#2F7F83' if dark else '#C4FFF0'), g * (.4 if dark else .5))

def E1(dark):   # 毛玻璃页 + 两侧露出邻页
    c = bg(dark)
    for x in (-176, 800): c = glass(c, (x, 262, 400, 408, 92), '#9FD9DE' if dark else '#FFFFFF', .2 if dark else .42, dark, 7, .24)
    c = glass(c, (222, 190, 580, 560, 148), '#26464C' if dark else '#FFFFFF', .72 if dark else .8, dark, 8, .36)
    return dots(grid(c, 512, 470, 134, 24, 43, dark), 826, dark)
def E2(dark):   # 去掉卡片，图标直接浮在底上，两侧露出邻页的一列
    c = bg(dark)
    for x, p in ((57, (5, 3, 1)), (809, (0, 8, 4))):
        for r in range(3): c = tile(c, x, 218 + r * 188, 158, 51, COL[p[r]], dark, .42)
    return dots(grid(c, 512, 485, 158, 30, 51, dark), 848, dark)
def E3(dark):   # 单色玻璃
    c = bg(dark)
    for i in range(9):
        c = glass(c, (512 - 1.5 * 158 - 28 + (i % 3) * 186, 480 - 1.5 * 158 - 28 + (i // 3) * 186, 158, 158, 51),
                  '#9FD9DE' if dark else '#FFFFFF', (.25 if dark else .42) if i != 4 else (.8 if dark else .95), dark, 6, .22)
    return dots(c, 836, dark)
def finish(c, dark):
    d = sdf(*BODY); c = rim(c, d, 7, .4 if dark else .7); a = cov(d)
    sh = np.roll(blur(a, 9), int(8 * U), 0) * .28
    al = a + sh * (1 - a); col = c * (a / np.maximum(al, 1e-6))[..., None]
    im = np.dstack([col, al]); return Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8), 'RGBA').resize((1024, 1024), Image.LANCZOS)
if __name__ == '__main__':
    out = sys.argv[1]
    if len(sys.argv) > 2:            # 对照系统图标校准圆角
        a = np.asarray(Image.open(sys.argv[2]).convert('RGBA').resize((N, N)))[..., 3] > 200
        ys, xs = np.where(a); print('official bbox', xs.min() / U, xs.max() / U, ys.min() / U, ys.max() / U)
        print(sorted((int((a != (sdf(100, 100, 824, 824, r, n) < 0)).sum()), r, n) for r in range(186, 300, 6) for n in (2, 2.25, 2.5, 2.8))[:3])
    for f in (E1, E2, E3):
        for dark in (False, True): finish(f(dark), dark).save(f'{out}/{f.__name__}{"-深色" if dark else ""}.png')
