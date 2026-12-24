#!/usr/bin/env python3
"""Kızıl Gölge siluetleri: kahraman katmanları, düşmanlar ve uygulama simgesi.

Bütün çizimler burada noktalarla tanımlıdır; design/ altına SVG, Assets.xcassets/Karakter altına PNG yazar.
Kuşam yalnızca vurgu rengini değiştirir (göz, kalkan, kuşak). Gereken: rsvg-convert.
"""
import json, pathlib, shutil, subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
DESIGN = ROOT / "design/karakter"
OUT = ROOT / "Bilge/Resources/Assets.xcassets/Karakter"
K, BONE, RED, COAL, GREY = "#0b0a0a", "#d9d2c3", "#c4161c", "#2b2625", "#8e8678"
SKINS = {"bozkir": RED, "orman": "#4c8a3f", "gece": "#3f74c4", "ates": "#ee6a1a", "buz": "#86d2ec", "altin": "#e0a62c"}
MOODS = ["sakin", "sevinc", "uzgun", "kirp"]


def pts(text):
    n = [float(v) for v in text.replace(",", " ").split()]
    return list(zip(n[::2], n[1::2]))


def flip(p, axis):
    return [(2 * axis - x, y) for x, y in p]


def poly(p, fill, extra=""):
    p = pts(p) if isinstance(p, str) else p
    return f'<polygon points="{" ".join(f"{x:g},{y:g}" for x, y in p)}" fill="{fill}" {extra}/>'


def cut(p):
    """Siyah parça: ince kemik rengi kenar, koyu zeminde de okunmasını sağlar."""
    return poly(p, K, f'stroke="{BONE}" stroke-width="7" stroke-linejoin="miter" stroke-miterlimit="3" paint-order="stroke"')


def line(d, color, width):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linecap="butt" stroke-linejoin="miter"/>'


def pole(x1, y1, x2, y2, width=15):
    d = f"M{x1},{y1} L{x2},{y2}"
    return line(d, BONE, width + 7) + line(d, K, width)


LETTER_B = "M-26,-46 V46 M-26,-46 H12 L30,-26 V-14 L12,0 H-26 M12,0 L36,20 V30 L16,46 H-26"


# MARK: Kahramanlar (800 x 900)

def eyes(mood, a, y=372):
    left = {"sakin": f"352,{y} 392,{y + 15} 387,{y + 25} 360,{y + 17}", "sevinc": f"346,{y - 4} 393,{y + 13} 386,{y + 29} 354,{y + 19}",
            "uzgun": f"352,{y + 24} 390,{y + 14} 388,{y + 23} 358,{y + 32}"}.get(mood)
    if not left:
        return ""
    return "".join(poly(p, a) for p in (pts(left), flip(pts(left), 400)))


def ata(a):
    return {
        "pelerin": cut("300,470 210,540 130,560 60,650 96,650 30,760 84,748 40,850 120,812 150,880 230,820 330,860 420,640 420,470"),
        "kol": pole(622, 890, 604, 96) + cut("602,6 632,100 606,146 576,102")
               + "".join(line(f"M604,150 q{34 + i * 11},{16 + i * 10} {52 + i * 13},{66 + i * 15}", a if i % 2 else K, 9) for i in range(6))
               + cut("540,470 596,540 640,622 646,664 606,676 582,640 520,590"),
        "govde": cut("332,862 316,898 380,898 392,850") + cut("468,862 484,898 420,898 408,850")
                 + cut("400,424 470,440 548,462 578,520 556,612 590,700 628,824 566,800 528,866 474,806 400,872 326,806 272,866 234,800 172,824 210,700 244,612 222,520 252,462 330,440")
                 + poly("262,474 330,452 356,476 300,520 246,540", COAL) + poly("538,474 470,452 444,476 500,520 554,540", COAL)
                 + poly("262,474 330,452 334,460 264,486", GREY) + line("M288,548 L400,604 L512,548 M296,588 L400,640 L504,588", COAL, 7)
                 + poly("272,642 528,642 534,672 266,672", a) + poly("382,634 418,634 424,680 400,694 376,680", K, f'stroke="{a}" stroke-width="5"')
                 + line("M400,700 V840 M330,690 L300,820 M470,690 L500,820", COAL, 7),
        "bas": cut("400,150 414,226 446,262 470,318 476,372 470,420 484,470 400,520 316,470 330,420 324,372 330,318 354,262 386,226")
               + poly("400,170 410,236 440,272 462,322 400,308", COAL) + line("M326,330 L400,314 L474,330 M328,346 L400,330 L472,346", GREY, 4)
               + poly("392,322 408,322 406,436 400,452 394,436", COAL)
               + "".join(line(f"M{338 + i * 25},{420} L{344 + i * 22},{484 - abs(i - 2.5) * 8:g}", COAL, 5) for i in range(6)),
        "kalkan": f'<circle cx="206" cy="640" r="112" fill="{K}" stroke="{BONE}" stroke-width="6"/><circle cx="206" cy="640" r="90" fill="none" stroke="{a}" stroke-width="9"/>'
                  + f'<g transform="translate(204 640) scale(1.12)">{line(LETTER_B, BONE, 15)}</g>' + line("M130,600 L168,622 M250,700 L282,690 M262,574 L232,598", COAL, 6),
        "eye": 372}


def hatun(a):
    return {
        "pelerin": cut("330,440 420,440 470,560 560,560 650,640 612,646 700,742 640,738 706,836 610,806 560,872 470,820 380,860 300,640")
                   + cut("352,330 300,420 306,470 262,540 280,590 236,660 262,706 226,776 282,730 290,660 322,600 316,540 350,470 380,400"),
        "kol": cut("592,566 624,574 668,430 696,280 700,130 664,50 664,250 636,410") + cut("596,570 622,578 594,674 568,666") + cut("552,548 660,580 654,604 546,572")
               + cut("520,470 566,520 612,590 600,632 566,634 500,566"),
        "govde": cut("352,850 336,898 392,898 396,846") + cut("448,850 464,898 408,898 404,846")
                 + cut("400,430 456,444 516,466 540,512 500,590 494,640 540,730 566,840 500,816 456,866 400,820 344,866 300,816 234,840 260,730 306,640 300,590 260,512 284,466 344,444")
                 + poly("296,474 346,452 366,480 318,520 282,530", COAL) + poly("504,474 454,452 434,480 482,520 518,530", COAL)
                 + poly("296,474 346,452 350,460 298,486", GREY) + line("M322,540 L400,592 L478,540", COAL, 7)
                 + poly("304,616 496,616 502,644 298,644", a) + poly("386,610 414,610 420,652 400,666 380,652", K, f'stroke="{a}" stroke-width="5"')
                 + line("M400,672 V800 M340,664 L312,800 M460,664 L488,800", COAL, 7),
        "bas": cut("400,196 424,236 480,216 468,270 480,330 470,396 440,440 400,462 360,440 330,396 320,330 332,270 320,216 376,236")
               + poly("332,270 400,250 468,270 474,300 400,280 326,300", a) + poly("392,262 408,262 412,284 400,298 388,284", BONE)
               + poly("342,396 400,412 458,396 440,436 400,456 360,436", COAL) + line("M330,340 L322,430 M470,340 L478,430", GREY, 6),
        "kalkan": f'<circle cx="222" cy="630" r="92" fill="{K}" stroke="{BONE}" stroke-width="6"/><circle cx="222" cy="630" r="72" fill="none" stroke="{a}" stroke-width="8"/>'
                  + f'<g transform="translate(220 630) scale(.9)">{line(LETTER_B, BONE, 15)}</g>',
        "eye": 336}


HEROES = {"ata": ata, "hatun": hatun}


# MARK: Düşmanlar (800 x 800), sola bakar

def thief():
    return (cut("520,420 640,440 730,540 744,660 690,740 560,740 500,640") + line("M560,470 L700,560 M530,560 L720,650", COAL, 8) + poly("600,410 650,370 672,392 630,446", K)
            + cut("300,770 262,796 360,796 384,752") + cut("470,770 462,796 566,796 552,752")
            + cut("400,300 470,340 540,420 566,560 548,700 590,780 490,752 430,790 370,748 280,784 316,690 262,560 288,420 344,344")
            + cut("300,430 190,520 150,500 132,526 196,580 330,520") + cut("150,520 30,440 60,500 134,548") + cut("330,560 220,660 180,650 170,680 232,714 372,620") + cut("186,660 70,700 130,708 190,692")
            + cut("400,60 470,120 520,220 510,330 440,392 380,400 316,372 280,300 296,190 340,110") + poly("330,190 420,170 470,230 460,320 400,362 336,346 306,290", "#000")
            + poly("410,80 462,130 500,220 492,300 470,220 430,150", COAL) + poly("300,560 540,560 546,590 296,590", COAL)
            + line("M340,450 L500,480 M330,500 L520,524", COAL, 7), "318,244 372,268 364,284 326,268", "446,252 398,270 404,286 440,274")


def wraith():
    return (cut("400,330 520,380 610,500 640,640 700,790 610,730 570,790 510,716 450,790 400,710 340,790 290,716 230,786 200,730 110,780 170,640 200,500 290,380")
            + cut("260,430 150,440 70,380 88,430 40,420 78,466 34,486 92,500 150,520 280,540") + cut("550,430 650,430 740,360 720,420 770,408 728,456 772,480 706,494 650,516 530,540")
            + cut("400,110 446,146 520,130 620,40 604,150 530,220 520,280 480,350 400,410 320,350 280,280 270,220 196,150 180,40 280,130 354,146")
            + poly("340,220 400,200 460,220 474,290 400,378 326,290", "#000") + line("M330,480 L300,690 M400,470 V680 M470,480 L500,690", COAL, 9)
            + poly("350,326 374,318 372,350 386,320 400,356 414,320 428,350 426,318 450,326 400,384", COAL), "326,236 388,262 378,284 336,268", "474,236 412,262 422,284 464,268")


def golem():
    return (cut("270,640 230,796 370,796 392,640") + cut("530,640 570,796 430,796 408,640")
            + cut("250,250 560,250 650,330 640,520 560,690 250,690 160,520 150,330") + cut("180,280 60,330 20,470 60,620 40,730 150,750 180,640 160,500 210,420")
            + cut("620,280 740,330 780,470 740,620 760,730 650,750 620,640 640,500 590,420")
            + cut("330,110 470,110 512,160 500,270 450,312 350,312 300,270 288,160") + poly("250,262 400,300 330,420 180,400 170,330", COAL) + poly("560,262 640,336 632,430 520,410 470,300", COAL)
            + poly("330,120 400,120 380,164 300,172", COAL) + poly("60,340 150,310 120,420 40,460", COAL)
            + line("M400,320 L370,430 L430,520 L392,690 M430,520 L520,560 M60,620 L160,600 M640,600 L742,622", RED, 9), "306,196 384,212 380,236 312,226", "494,196 416,212 420,236 488,226")


def dragon():
    spikes = ("470,262 560,250 524,336", "534,340 636,350 578,424", "584,440 690,470 612,530")
    return (cut("440,470 500,250 600,120 790,30 748,150 798,190 730,262 780,330 690,380 716,470 600,500 560,620") + cut("400,430 380,300 250,130 60,40 110,150 50,190 130,250 90,330 200,350 230,430 330,450")
            + line("M600,126 L640,420 M600,126 L724,262 M600,126 L742,152 M256,136 L300,400 M256,136 L136,246 M256,136 L112,152", COAL, 7)
            + cut("600,630 730,610 776,500 798,660 720,780 600,790") + "".join(cut(x) for x in spikes)
            + cut("290,340 400,240 510,300 590,440 630,620 690,796 300,796 370,690 360,570 320,480 270,420")
            + cut("360,250 390,130 540,50 478,160 470,300") + cut("96,404 200,398 270,410 350,410 330,470 220,466 140,446")
            + cut("440,250 340,206 240,232 120,276 48,322 60,366 180,362 260,380 340,420 430,376 474,310")
            + poly("340,216 420,250 450,306 380,330 330,270", COAL)
            + "".join(poly(f"{84 + i * 36},{364} {108 + i * 36},{364} {94 + i * 36},{396 - i * 2}", BONE) for i in range(5))
            + poly("130,408 150,408 142,384", BONE) + poly("190,404 210,404 200,380", BONE)
            + cut("430,520 280,560 230,640 190,716 236,694 246,744 282,694 314,732 326,650 470,620")
            + line("M330,500 L430,470 M372,580 L470,540 M400,690 L560,670 M370,744 L600,728", COAL, 8) + line("M72,322 L96,326", RED, 6), "252,284 330,268 318,296 270,304", None)


def han():
    return (pole(170, 796, 138, 120, 17) + cut("132,150 40,110 10,220 48,330 138,300 142,250 110,226 136,200") + cut("144,150 214,130 238,216 214,290 148,286")
            + cut("330,760 300,796 400,796 400,740") + cut("500,760 530,796 430,796 430,740")
            + cut("400,290 540,320 700,380 730,480 660,500 680,640 760,790 640,750 560,796 480,740 410,790 340,740 250,796 210,740 110,776 160,640 170,500 90,480 130,380 270,320")
            + cut("250,430 170,480 116,470 108,520 170,556 290,520")
            + poly("270,330 130,386 100,470 220,450 330,400", COAL) + poly("540,330 690,388 716,470 600,450 480,400", COAL)
            + "".join(cut(p) for p in ("150,380 120,300 200,362", "210,352 200,270 262,340", "660,380 700,300 610,362", "600,352 616,270 548,340"))
            + cut("400,120 440,150 500,140 590,40 600,170 530,240 520,310 470,380 400,410 330,380 280,310 270,240 200,170 210,40 300,140 360,150")
            + poly("336,250 400,270 464,250 474,300 440,360 400,384 360,360 326,300", "#000") + poly("390,150 410,150 408,330 400,350 392,330", GREY)
            + poly("236,560 570,560 580,596 226,596", COAL) + line("M400,610 V780 M320,610 L270,780 M480,610 L530,780", COAL, 8)
            + poly("360,158 368,96 384,140 400,72 416,140 432,96 440,158", K, f'stroke="{BONE}" stroke-width="5"'), "330,268 388,290 380,308 340,296", "470,268 412,290 420,308 460,296")


FOES = {"hirsiz": thief, "cin": wraith, "dev": golem, "ejder": dragon, "han": han}


# MARK: Sahne ve simge

def scene():
    sun = f'<rect width="1024" height="1024" fill="{BONE}"/><circle cx="512" cy="430" r="350" fill="{RED}"/>'
    sun += "".join(f'<rect x="150" y="{y}" width="724" height="{h}" fill="{BONE}"/>' for y, h in ((452, 14), (532, 20), (616, 27), (704, 34)))
    return (sun + poly("0,760 150,630 250,720 330,670 420,790 1024,790 1024,1024 0,1024", GREY)
            + poly("1024,680 900,590 800,720 700,690 600,810 1024,930", GREY) + poly("0,900 260,850 512,810 780,860 1024,890 1024,1024 0,1024", K))


def icon():
    h = ata(RED)
    body = h["pelerin"] + h["kol"] + h["govde"] + h["kalkan"] + h["bas"] + eyes("sakin", RED, h["eye"])
    return svg(scene() + f'<g transform="translate(512 0) scale(1.13) translate(-404 22)">{body}</g>', 1024, 1024)


def svg(body, w, h):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}">{body}</svg>\n'


def imageset(name, text, width):
    folder = OUT / f"{name}.imageset"
    folder.mkdir(parents=True, exist_ok=True)
    subprocess.run(["rsvg-convert", "-w", str(width), "-o", str(folder / f"{name}.png")], input=text.encode(), check=True)
    (folder / "Contents.json").write_text(json.dumps({"images": [{"idiom": "universal", "filename": f"{name}.png"}],
                                                      "info": {"author": "xcode", "version": 1}}, indent=1))


def main():
    shutil.rmtree(OUT, ignore_errors=True)
    OUT.mkdir(parents=True)
    (OUT / "Contents.json").write_text(json.dumps({"info": {"author": "xcode", "version": 1}}))
    DESIGN.mkdir(parents=True, exist_ok=True)
    (ROOT / "design/bilge-ikon.svg").write_text(icon(), encoding="utf-8")
    for hero, build in HEROES.items():
        for skin, color in SKINS.items():
            h = build(color)
            for part in ("pelerin", "kol", "govde", "kalkan"):
                imageset(f"{hero}-{skin}-{part}", svg(h[part], 800, 900), 640)
            for mood in MOODS:
                imageset(f"{hero}-{skin}-bas-{mood}", svg(h["bas"] + eyes(mood, color, h["eye"]), 800, 900), 640)
            if skin == "bozkir":
                order = ("pelerin", "kol", "govde", "kalkan", "bas")
                (DESIGN / f"{hero}.svg").write_text(svg("".join(h[p] for p in order) + eyes("sakin", color, h["eye"]), 800, 900), encoding="utf-8")
    for foe, build in FOES.items():
        body, *eye = build()
        lit = "".join(poly(e, RED) for e in eye if e)
        imageset(f"d-{foe}-sakin", svg(body + lit, 800, 800), 640)
        # Darbe karesi: siyah ile kızıl yer değiştirir.
        hit = body.replace(K, "@").replace(COAL, "#7d0c10").replace("#000", "#7d0c10").replace("@", RED)
        imageset(f"d-{foe}-darbe", svg(hit + "".join(poly(e, BONE) for e in eye if e), 800, 800), 640)
        (DESIGN / f"d-{foe}.svg").write_text(svg(body + lit, 800, 800), encoding="utf-8")


if __name__ == "__main__":
    main()
