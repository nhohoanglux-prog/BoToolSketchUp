#!/usr/bin/env python3
"""Vẽ icon khối 3D (trục đo) cho từng tool: python3 ve_icon.py. Nền trong suốt, kiểu icon extension SketchUp."""
import os
C = dict(red='#e5484d', orange='#f5821f', yellow='#ffc53d', green='#30a46c', teal='#12a594', blue='#2f7cf6',
         violet='#7c5cd6', gray='#9aa3b2', dark='#3d4451', wood='#d39a5b', brick='#cf5b3f', white='#eef1f6', pink='#d6409f')

def mix(c, t, k):
    a = [int(c[i:i+2], 16) for i in (1, 3, 5)]; b = [int(t[i:i+2], 16) for i in (1, 3, 5)]
    return '#%02x%02x%02x' % tuple(round(x + (y - x) * k) for x, y in zip(a, b))
lite = lambda c, k=.42: mix(c, '#ffffff', k)
deep = lambda c, k=.3: mix(c, '#101322', k)

def P(x, y, z, ox=24, oy=24):  # x sang phải-xuống, y sang trái-xuống, z lên
    return (ox + (x - y) * .866, oy + (x + y) * .5 - z)
def poly(pts, fill, line=None, w=.8):
    d = 'M' + ' L'.join('%.1f %.1f' % p for p in pts) + 'Z'
    return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>' % (d, fill, line or fill, w)
def box(x, y, z, dx, dy, dz, c, **o):
    q = lambda a, b, h: P(x + a, y + b, z + h, **o)
    e = deep(c, .45)
    return (poly([q(0, dy, dz), q(dx, dy, dz), q(dx, dy, 0), q(0, dy, 0)], c, e) +
            poly([q(dx, 0, dz), q(dx, dy, dz), q(dx, dy, 0), q(dx, 0, 0)], deep(c), e) +
            poly([q(0, 0, dz), q(dx, 0, dz), q(dx, dy, dz), q(0, dy, dz)], lite(c), e))
def cyl(cx, cy, r, h, c):
    e, ry = deep(c, .45), r * .55
    return ('<path d="M%.1f %.1f v%.1f a%.1f %.1f 0 0 0 %.1f 0 v%.1f Z" fill="%s" stroke="%s" stroke-width=".8"/>' % (cx - r, cy - h, h, r, ry, 2 * r, -h, c, e) +
            '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="%s" stroke="%s" stroke-width=".8"/>' % (cx, cy - h, r, ry, lite(c), e))
def line(d, c, w=3.4):  # nét nổi: viền đậm dưới, màu trên
    f = '<path d="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linecap="round" stroke-linejoin="round"/>'
    return f % (d, deep(c, .45), w + 1.6) + f % (d, c, w)
def shape(d, c):
    return '<path d="%s" fill="%s" stroke="%s" stroke-width="1" stroke-linejoin="round"/>' % (d, c, deep(c, .45))
def dot(x, y, r, c):
    return '<circle cx="%s" cy="%s" r="%s" fill="%s" stroke="%s" stroke-width="1"/>' % (x, y, r, c, deep(c, .45))
def arrow(x1, y1, x2, y2, c, w=3.2):
    import math
    a = math.atan2(y2 - y1, x2 - x1); h = 8
    pts = [(x2, y2), (x2 - h * math.cos(a - .55), y2 - h * math.sin(a - .55)), (x2 - h * math.cos(a + .55), y2 - h * math.sin(a + .55))]
    return line('M%.1f %.1f L%.1f %.1f' % (x1, y1, x2 - 5 * math.cos(a), y2 - 5 * math.sin(a)), c, w) + poly(pts, c, deep(c, .45), 1)
def cube(c, s=17, oy=24, ox=24):
    return box(-s / 2, -s / 2, -s / 2, s, s, s, c, ox=ox, oy=oy)

I = {}
I['BaoCaoVatLieu'] = shape('M10 8 H36 V42 H10 Z', C['white']) + shape('M17 5 H29 V11 H17 Z', C['gray']) + ''.join(
    '<rect x="14" y="%d" width="6" height="5" rx="1" fill="%s"/><rect x="23" y="%d" width="9" height="3" rx="1" fill="#9aa3b2"/>' % (y, C[k], y + 1) for y, k in [(16, 'red'), (25, 'orange'), (34, 'teal')])
I['CayMoHinh'] = box(-10, -10, -19, 20, 20, 4, C['gray']) + line('M24 38 V22 M24 30 L18 24 M24 27 L31 21', C['wood'], 2.4) + cyl(16, 23, 8, 3, C['green']) + cyl(33, 20, 9, 3, C['green']) + cyl(24, 13, 10, 3, C['teal'])
I['CatMoHinh'] = box(-17, -10, -14, 16, 20, 20, C['wood']) + box(1, -10, -14, 16, 20, 20, C['wood']) + poly([P(-1, -13, 8), P(1, -13, 8), P(1, 13, 8), P(-1, 13, 8)], C['red'], deep(C['red'], .45), 1) + line('M24 4 L24 44', C['red'], 2.2)
I['ChayFileRb'] = shape('M9 5 H29 L39 15 V43 H9 Z', C['white']) + shape('M29 5 V15 H39 Z', C['gray']) + shape('M19 20 L34 29 L19 38 Z', C['red'])
I['DungBoiCanh'] = box(-18, -18, -16, 36, 36, 5, C['green']) + box(-13, -12, -11, 10, 10, 13, C['white']) + box(2, -4, -11, 10, 10, 20, C['orange']) + line('M9 33 Q20 36 24 42', C['blue'], 2.6)
I['DoVatLieu'] = box(-13, -13, -20, 26, 26, 5, C['blue']) + shape('M11 17 L25 7 L38 21 L24 31 Z', C['gray']) + shape('M11 17 L25 7 L29 11 L15 21 Z', C['white']) + line('M17 13 C13 3 25 0 27 9', C['dark'], 1.8) + shape('M38 21 C44 28 45 36 40 36 C35 36 35 28 38 21 Z', C['orange'])
I['LenhDaLuu'] = box(-16, -12, -16, 32, 24, 6, C['gray']) + box(-13, -9, -10, 26, 18, 6, C['blue']) + shape('M19 8 L35 17 L19 26 Z', C['green'])
I['DoiTyLe'] = cube(C['blue'], 22, 20, 18) + cube(C['orange'], 11, 34, 37) + arrow(28, 8, 41, 23, C['red'], 2.6)
I['DucLoTuong'] = box(-17, -3, -14, 34, 6, 28, C['wood']) + poly([P(-8, 3, -7), P(7, 3, -7), P(7, 3, 8), P(-8, 3, 8)], C['dark'], deep(C['wood'], .6), 1.4) + arrow(5, 43, 19, 29, C['red'])
I['GhiChu'] = shape('M7 9 H41 V32 H24 L15 41 V32 H7 Z', C['yellow']) + line('M14 17 H34 M14 24 H28', C['dark'], 1.8)
I['GiamLag'] = cube(C['teal'], 18, 24, 20) + shape('M32 3 L21 26 H29 L23 45 L43 19 H33 L39 3 Z', C['yellow'])
I['HoanDoiTang'] = box(-14, 0, -18, 12, 12, 30, C['orange']) + box(3, -9, -18, 12, 12, 17, C['blue']) + arrow(14, 9, 39, 9, C['green'], 2.6) + arrow(40, 43, 18, 43, C['red'], 2.6)
I['HuongVan'] = box(-14, -14, -6, 28, 28, 6, C['wood']) + ''.join('<path d="M%.1f %.1f Q%.1f %.1f %.1f %.1f" fill="none" stroke="#8a5424" stroke-width="1.2"/>' % (P(-13, y, 0) + P(0, y + 4, 0) + P(13, y, 0)) for y in (-9, -2, 5)) + arrow(10, 9, 40, 22, C['blue'])
I['KhoiIn3D'] = box(-15, -15, -20, 30, 30, 4, C['dark']) + box(-8, -8, -16, 16, 16, 15, C['orange']) + shape('M19 4 H31 V11 L27 16 H23 L19 11 Z', C['gray']) + line('M25 17 V19', C['orange'], 2)
I['KhoiPhucVatLieu'] = cube(C['violet'], 16, 27) + line('M9 22 C8 10 20 3 31 7', C['green']) + poly([(29, 1), (41, 11), (27, 15)], C['green'], deep(C['green'], .45), 1)
I['LuuGiaoDien'] = shape('M7 7 H35 L41 13 V41 H7 Z', C['blue']) + shape('M14 7 H31 V19 H14 Z', C['white']) + shape('M13 26 H35 V41 H13 Z', C['white']) + line('M18 32 H30 M18 36 H26', C['gray'], 1.4) + '<rect x="24" y="9" width="4" height="8" fill="#3d4451"/>'
I['MatBangXien'] = box(-13, -13, -17, 26, 26, 9, C['gray']) + box(-13, -13, -8, 26, 4, 9, C['dark']) + box(-13, -9, -8, 4, 22, 9, C['dark']) + box(1, -9, -8, 3, 14, 9, C['red']) + poly([P(-13, -13, 13), P(13, -13, 13), P(13, 13, 13), P(-13, 13, 13)], 'none', C['blue'], 1.8)
I['Scale2Diem'] = shape('M6 10 H42 V38 H6 Z', C['white']) + shape('M8 36 L19 22 L27 30 L32 25 L40 36 Z', C['green']) + dot(33, 17, 3.5, C['yellow']) + arrow(12, 42, 38, 6, C['red'], 2.6) + dot(12, 42, 4, C['red'])
I['SoVoiNguoi'] = box(2, -8, -18, 12, 12, 17, C['wood']) + dot(14, 10, 5, C['blue']) + shape('M8 17 H20 L21 31 H18 L17 44 H14.5 L14 33 L13.5 44 H11 L10 31 H7 Z', C['blue']) + line('M42 6 V40 M39 6 H45 M39 40 H45', C['red'], 1.8)
I['SuaLoiCat'] = cube(C['teal'], 18, 26) + poly([(5, 33), (43, 12), (43, 19), (5, 40)], C['red'], deep(C['red'], .45), 1) + line('M29 8 L34 13 L43 3', C['green'])
I['SuaThanhGo'] = box(-18, -4, -10, 36, 8, 8, C['wood']) + shape('M30 5 L42 17 L27 32 L15 35 L18 23 Z', C['yellow']) + shape('M15 35 L18 23 L27 32 Z', C['white']) + shape('M30 5 L34 1 L46 13 L42 17 Z', C['pink'])
I['TamTron'] = cyl(24, 30, 19, 6, C['blue']) + '<ellipse cx="24" cy="24" rx="12" ry="6.6" fill="none" stroke="#fff" stroke-width="1.6"/>' + line('M24 23 V9', C['dark'], 1.8) + dot(24, 8, 5, C['red'])
I['ThepI'] = box(-16, -8, -13, 32, 16, 4, C['gray']) + box(-16, -2, -9, 32, 4, 16, C['gray']) + box(-16, -8, 7, 32, 16, 4, C['red'])
I['TinhGoTreo'] = line('M12 4 V21 M36 4 V21', C['dark'], 1.4) + box(-15, -10, -12, 30, 20, 5, C['wood']) + box(-15, -10, -5, 30, 3, 3, C['yellow']) + box(-15, 7, -5, 30, 3, 3, C['yellow']) + line('M7 4 H41', C['dark'], 2.6)
I['TuLuu'] = shape('M6 6 H29 L34 11 V34 H6 Z', C['blue']) + shape('M12 6 H26 V15 H12 Z', C['white']) + dot(33, 33, 12, C['green']) + line('M33 26 V33 L38 36', C['white'], 2)
def brick(x, y, z, l=15): return box(x, y, z, l, 8, 6, C['brick'])
I['TuongGachCong'] = brick(-17, 2, -15) + brick(-1, -3, -15) + brick(14, -10, -15, 11) + brick(-10, 0, -8) + brick(6, -6, -8) + brick(-3, -2, -1)
I['CauNoiMCP'] = box(-16, -6, -14, 14, 14, 14, C['orange']) + box(6, -6, -14, 14, 14, 14, C['blue']) + line('M14 18 Q24 6 35 18', C['green'], 4) + dot(14, 18, 4, C['green']) + dot(35, 18, 4, C['green'])
I['KhoiDongLai'] = box(-14, -14, -18, 28, 28, 6, C['dark']) + line('M36 17 A13 13 0 1 0 37 25', C['green'], 4) + poly([(30, 17), (43, 9), (42, 24)], C['green'], deep(C['green'], .45), 1) + shape('M19 17 L30 23 L19 30 Z', C['orange'])
I['TatThanhCongCu'] = box(-17, -12, -14, 34, 24, 5, C['gray']) + box(-17, -12, -4, 34, 24, 5, C['blue']) + dot(33, 33, 12, C['red']) + line('M28 28 L38 38 M38 28 L28 38', C['white'], 2.6)
I['MauThanhCongCu'] = box(-18, -13, -12, 36, 26, 5, C['gray']) + box(-15, -10, -3, 13, 9, 6, C['blue']) + box(2, -10, -3, 13, 9, 6, C['green']) + box(-15, 2, -3, 13, 9, 6, C['orange']) + box(2, 2, -3, 13, 9, 6, C['red'])
I['DanChay'] = box(-18, -13, -12, 36, 26, 5, C['gray']) + box(-15, -10, -3, 30, 20, 4, C['blue']) + shape('M19 14 L34 24 L19 34 Z', C['green']) + line('M14 17 L18 21 M14 25 L18 25', C['white'], 2)
I['LenhMoi'] = box(-16, -12, -10, 32, 24, 8, C['violet']) + shape('M27 6 L14 27 L23 27 L19 42 L34 19 L25 19 Z', C['orange'])
I['OngKinh'] = box(-16, -12, -8, 30, 24, 16, C['gray']) + dot(27, 24, 10, C['blue']) + dot(27, 24, 4, C['white'])
I['XuatDAE'] = cube(C['violet'], 19, 30, 19) + arrow(27, 23, 43, 6, C['orange'])
I['PavilionYongding'] = box(-17, -17, -18, 34, 34, 4, C['green']) + line('M13 34 V20 M35 34 V20 M24 38 V24', C['wood'], 2.2) + shape('M4 20 L17 9 L26 17 L36 6 L45 17 L36 23 L26 30 L17 21 L8 27 Z', C['orange'])
I['DayTreo'] = line('M8 40 L34 14', C['gray'], 2.6) + line('M34 14 C32 4 44 2 43 11 C43 17 38 17 36 16', C['orange'], 2.8) + dot(8, 40, 4, C['blue'])
I['VeTrenMat'] = poly([(3, 30), (24, 20), (45, 30), (24, 41)], lite(C['blue']), deep(C['blue']), 1.4) + line('M16 30 L30 27', C['dark'], 1.8) + line('M30 27 L42 6', C['orange'], 4) + dot(30, 27, 2.5, C['red'])
I['NetNhat'] = poly([(6, 16), (24, 7), (42, 16), (24, 25)], '#f4ead9', '#8a8a8a', 1) + poly([(6, 16), (24, 25), (24, 43), (6, 34)], '#e6d3b6', '#8a8a8a', 1) + poly([(24, 25), (42, 16), (42, 34), (24, 43)], '#d8c09c', '#8a8a8a', 1)
I['KhungGan'] = box(-17, -2, -16, 34, 4, 30, C['wood']) + ''.join(box(x, 2, -16, 4, 4, 30, C['orange']) for x in (-15, -2, 11)) + line('M11 26 L4 43 M37 20 L44 37', C['dark'], 2.6)

I['GiaoCatNangCao'] = box(-19, -9, -12, 24, 20, 16, C['blue']) + box(-3, -11, -6, 24, 20, 16, C['orange']) + line('M-1 30 L23 18', C['red'], 3.2)
I['DanGiay'] = shape('M5 24 L27 14 L45 27 L23 40 Z', C['white']) + poly([(14, 25), (26, 20), (35, 27), (23, 33)], lite(C['orange']), deep(C['orange']), 1.4) + shape('M8 7 L20 4 L20 20 L8 24 Z', C['wood']) + arrow(24, 5, 30, 18, C['red'], 2.4)
I['NhinThang'] = poly([(6, 14), (30, 4), (44, 20), (20, 34)], lite(C['blue']), deep(C['blue']), 1.4) + arrow(25, 19, 25, 44, C['red'], 2.6) + dot(25, 19, 3, C['red'])
I['GoChu'] = box(-17, -12, -12, 34, 24, 5, C['gray']) + shape('M14 9 H34 V15 H27 V34 H21 V15 H14 Z', C['blue']) + arrow(22, 43, 40, 43, C['red'], 2.4)
I['DauMaiTuong'] = poly([(8, 8), (20, 3), (20, 38), (8, 45)], lite(C['gray']), deep(C['gray']), 1.4) + poly([(20, 14), (44, 27), (32, 34), (8, 20)], lite(C['orange']), deep(C['orange']), 1.4) + arrow(8, 20, 20, 13, C['red'], 3.0) + dot(8, 20, 3, C['red']) + dot(20, 13, 3, C['red'])
I['KichThuocMai'] = poly([(4, 30), (24, 14), (30, 22), (10, 38)], lite(C['red']), deep(C['red']), 1.4) + poly([(24, 14), (44, 24), (48, 34), (30, 22)], lite(C['blue']), deep(C['blue']), 1.4) + arrow(8, 8, 42, 8, C['dark'], 2.4) + line('M8 4 V28 M42 4 V20', C['dark'], 1.6)
I['HienTatCa'] = shape('M4 24 C12 9 36 9 44 24 C36 39 12 39 4 24 Z', C['white']) + dot(24, 24, 10, C['blue']) + dot(24, 24, 4, C['dark']) + dot(27, 21, 2, C['white']) + line('M35 39 L39 43 L46 33', C['green'])
I['CayNguoi'] = shape('M15 4 C27 4 30 18 22 25 C18 29 10 28 7 24 C1 17 4 4 15 4 Z', C['green']) + line('M15 24 V44', C['wood'], 3) + dot(35, 17, 5.5, C['gray']) + shape('M29 25 H41 L39 36 H37 V45 H33 V36 H31 Z', C['dark'])

if __name__ == '__main__':
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'MaNguon/phuc_botool/tools')
    missing = [d for d in os.listdir(root) if d not in I]
    assert not missing, 'Tool chưa có hình vẽ: %s' % missing
    for k, v in I.items():
        open(os.path.join(root, k, 'icon.svg'), 'w', encoding='utf-8').write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="-3 -3 54 54">' + v + '</svg>\n')
    print('OK', len(I))
