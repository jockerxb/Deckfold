"""E 原稿 + 毛玻璃。图形位置、尺寸、圆角、颜色与 E.svg 完全一致，只换卡片和邻页的材质。"""
import sys
from make_icon import *
TILES = [('#FF6B5E','#F03A2E'),('#FFB340','#FF8A00'),('#FFD84D','#F7B500'),('#5EDC7B','#28B84C'),('#4FD3E8','#1AA6C8'),
         ('#4C9BFF','#1667F0'),('#8E7BFF','#5B45E0'),('#E57BFF','#B23BE0'),('#FF7BAE','#F0357B')]
def rr(x, y, w, h, r): return (x, y, w, h, r, 2)            # SVG 的普通圆弧圆角
def frost(c, box, a, sh):
    d = sdf(*box); c = shadow(c, d, 14, 18, sh); b = blur(c, 24)
    t = np.clip((yy - box[1]) / box[3], 0, 1)
    c = over(c, b * (1 - a) + a, cov(d) * 1.0)
    c = over(c, np.ones(3, np.float32), cov(d) * .22 * np.clip(1 - t * 2.2, 0, 1) * (1 - a))   # 上半部受光
    return rim(c, d, 8, .9)
def E(card, side):
    # 渐变与 SVG 相同：objectBoundingBox 内 (0,0)→(.3,1)
    t = np.clip(((xx - 100) / 824 * .3 + (yy - 100) / 824) / 1.09, 0, 1)[..., None]
    c = rgb('#3FD6C0') * (1 - t) + rgb('#0E7FA8') * t
    for x in (-30, 834): c = frost(c, rr(x, 268, 220, 400, 70), side, .14)
    c = frost(c, rr(232, 208, 560, 520, 104), card, .3)
    for i in range(9):
        x, y = 308 + i % 3 * 144, 264 + i // 3 * 144
        c = over(c, vgrad(*TILES[i], y, 120), cov(sdf(*rr(x, y, 120, 120, 36))))
    for k, (o, r) in enumerate(((.45, 19), (1, 24), (.45, 19))):
        c = over(c, np.ones(3, np.float32), cov(np.hypot(xx - 512 - (k - 1) * 76, yy - 812) - r) * o)
    d = sdf(*rr(100, 100, 824, 824, 186)); c = rim(c, d, 7, .6); a = cov(d)
    sh = np.roll(blur(a, 9), int(8 * U), 0) * .28; al = a + sh * (1 - a)
    im = np.dstack([c * (a / np.maximum(al, 1e-6))[..., None], al])
    return Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8), 'RGBA').resize((1024, 1024), Image.LANCZOS)
if __name__ == '__main__':
    for n, card, side in (('E-玻璃轻', .78, .34), ('E-玻璃中', .58, .28), ('E-玻璃强', .36, .22)):
        E(card, side).save(f'{sys.argv[1]}/{n}.png')
