"""A small drawing kit for the model references: shapes in studs, y points up, light from the
upper left. Every sheet is a plain SVG file. Used by tools/references.py."""
import math

SIZE = (560, 520)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def tone(color, k):
    """k > 1 lighter, k < 1 darker; shadows drift towards violet, lights towards cream."""
    return mix(color, (255, 246, 226), min(1, k - 1)) if k >= 1 else mix((24, 18, 44), color, k)


def css(color):
    return "#%02x%02x%02x" % tuple(max(0, min(255, round(c))) for c in color)


class Sketch:
    def __init__(self, title, swatches):
        self.title, self.swatches = title, swatches
        self.out, self.defs, self.known = [], [], {}
        self.scale, self.ox, self.oy = 10, SIZE[0] / 2, SIZE[1] - 60

    # Part of the sheet between two fractions of its width; `wide` and `tall` in studs.
    def view(self, left, right, wide, tall, floor=62, player=False, ground=True):
        x0, x1 = left * SIZE[0] + 14, right * SIZE[0] - 14
        room = x1 - x0
        if player:
            wide = wide + 5.5
        self.scale = min(room / wide, (SIZE[1] - floor - 58) / tall)
        self.ox, self.oy = (x0 + x1) / 2, SIZE[1] - floor
        if player:
            self.ox += 2.6 * self.scale
        if ground:
            self.out.append(f'<ellipse cx="{self.ox:.1f}" cy="{self.oy:.1f}" rx="{wide * 0.46 * self.scale:.1f}" ry="{max(5, wide * 0.03 * self.scale):.1f}" fill="#1b1c24" opacity="0.55"/>')
        if player:
            self.player(-wide / 2 + 0.4)
        return self

    def player(self, x):
        c = (224, 136, 52)
        for p, k in (([(x - 1, 2), (x + 1, 2), (x + 1, 4), (x - 1, 4)], 1), ([(x - 1.9, 2), (x - 1.05, 2), (x - 1.05, 4), (x - 1.9, 4)], 0.92),
                     ([(x + 1.05, 2), (x + 1.9, 2), (x + 1.9, 4), (x + 1.05, 4)], 0.8), ([(x - 1, 0), (x - 0.05, 0), (x - 0.05, 2), (x - 1, 2)], 0.94),
                     ([(x + 0.05, 0), (x + 1, 0), (x + 1, 2), (x + 0.05, 2)], 0.82)):
            self.poly(p, c, k, edge=False)
        self.ell(x, 4.7, 0.62, 0.62, c, 1)

    def at(self, p):
        return self.ox + p[0] * self.scale, self.oy - p[1] * self.scale

    def path(self, points):
        return " ".join(f"{x:.1f},{y:.1f}" for x, y in map(self.at, points))

    def poly(self, points, color, k=1.0, edge=True, alpha=1):
        line = f' stroke="{css(tone(color, k * 0.62))}" stroke-width="1" stroke-linejoin="round"' if edge else ""
        self.out.append(f'<polygon points="{self.path(points)}" fill="{css(tone(color, k))}" opacity="{alpha}"{line}/>')

    def round(self, color, k=1.0):
        key = ("r", color, k)
        if key not in self.known:
            self.known[key] = f"g{len(self.known)}"
            self.defs.append(f'<radialGradient id="{self.known[key]}" cx="0.34" cy="0.26" r="0.86"><stop offset="0" stop-color="{css(tone(color, k * 1.22))}"/><stop offset="0.5" stop-color="{css(tone(color, k))}"/><stop offset="1" stop-color="{css(tone(color, k * 0.55))}"/></radialGradient>')
        return f"url(#{self.known[key]})"

    def barrel(self, color, k=1.0):
        key = ("b", color, k)
        if key not in self.known:
            self.known[key] = f"g{len(self.known)}"
            self.defs.append(f'<linearGradient id="{self.known[key]}"><stop offset="0" stop-color="{css(tone(color, k * 0.84))}"/><stop offset="0.3" stop-color="{css(tone(color, k * 1.14))}"/><stop offset="1" stop-color="{css(tone(color, k * 0.5))}"/></linearGradient>')
        return f"url(#{self.known[key]})"

    def ell(self, x, y, rx, ry, color, k=1.0, turn=0, flat=False, alpha=1):
        cx, cy = self.at((x, y))
        fill = css(tone(color, k)) if flat else self.round(color, k)
        self.out.append(f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{rx * self.scale:.1f}" ry="{ry * self.scale:.1f}" fill="{fill}" opacity="{alpha}" transform="rotate({-turn} {cx:.1f} {cy:.1f})"/>')

    def line(self, points, width, color, k=1.0, alpha=1):
        self.out.append(f'<polyline points="{self.path(points)}" fill="none" stroke="{css(tone(color, k))}" stroke-width="{max(0.8, width * self.scale):.1f}" stroke-linecap="round" stroke-linejoin="round" opacity="{alpha}"/>')

    def glow(self, x, y, r, color, alpha=0.55):
        key = ("o", color)
        if key not in self.known:
            self.known[key] = f"g{len(self.known)}"
            self.defs.append(f'<radialGradient id="{self.known[key]}"><stop offset="0" stop-color="{css(color)}" stop-opacity="0.95"/><stop offset="0.35" stop-color="{css(color)}" stop-opacity="0.4"/><stop offset="1" stop-color="{css(color)}" stop-opacity="0"/></radialGradient>')
        cx, cy = self.at((x, y))
        self.out.append(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r * self.scale:.1f}" fill="url(#{self.known[key]})" opacity="{alpha}"/>')

    # Tapered limb through points, smoothed.
    def limb(self, points, radii, color, k=1.0, steps=10):
        path, size = self.smooth(points, steps), self.smooth([(r, 0) for r in radii], steps) if len(radii) == len(points) else None
        count = len(path)
        left, right = [], []
        for i, (x, y) in enumerate(path):
            a, b = path[max(0, i - 1)], path[min(count - 1, i + 1)]
            dx, dy = b[0] - a[0], b[1] - a[1]
            length = math.hypot(dx, dy) or 1
            r = size[i][0] if size else radii[0] + (radii[1] - radii[0]) * i / (count - 1)
            r = max(r, 0.01)
            left.append((x - dy / length * r, y + dx / length * r))
            right.append((x + dy / length * r, y - dx / length * r))
        self.poly(left + right[::-1], color, k)
        # the side away from the light
        middle = [((a[0] + b[0] * 2.4) / 3.4, (a[1] + b[1] * 2.4) / 3.4) for a, b in zip(left, right)]
        down = sum(b[0] - a[0] for a, b in zip(left, right)) >= 0
        self.poly((middle + right[::-1]) if down else ([((a[0] * 2.4 + b[0]) / 3.4, (a[1] * 2.4 + b[1]) / 3.4) for a, b in zip(left, right)] + left[::-1]), color, k * 0.72, edge=False, alpha=0.8)

    @staticmethod
    def smooth(points, steps):
        if len(points) < 3:
            a, b = points[0], points[-1]
            return [(a[0] + (b[0] - a[0]) * i / steps, a[1] + (b[1] - a[1]) * i / steps) for i in range(steps + 1)]
        out, n = [], len(points)
        for i in range(n - 1):
            p0, p1, p2, p3 = points[max(0, i - 1)], points[i], points[i + 1], points[min(n - 1, i + 2)]
            for s in range(steps):
                t = s / steps
                out.append(tuple(0.5 * (2 * p1[j] + (p2[j] - p0[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t * t + (3 * p1[j] - p0[j] - 3 * p2[j] + p3[j]) * t ** 3) for j in (0, 1)))
        out.append(points[-1])
        return out

    # Block seen a little from the right and from above.
    def box(self, x, y, w, h, color, d=None, k=1.0):
        d = w * 0.3 if d is None else d
        a, b = d * 0.5, d * 0.32
        l, r = x - w / 2, x + w / 2
        self.poly([(l, y), (r, y), (r, y + h), (l, y + h)], color, k)
        if d:
            self.poly([(r, y), (r + a, y + b), (r + a, y + h + b), (r, y + h)], color, k * 0.66)
            self.poly([(l, y + h), (r, y + h), (r + a, y + h + b), (l + a, y + h + b)], color, k * 1.16)

    # Round column; `top` is the radius at the upper end.
    def drum(self, x, y, r, h, color, top=None, k=1.0, lid=True):
        top = r if top is None else top
        e = 0.2
        (x0, y0), (x1, y1) = self.at((x - r, y)), self.at((x + r, y))
        (x2, y2), (x3, y3) = self.at((x + top, y + h)), self.at((x - top, y + h))
        rx, ry, tx, ty = r * self.scale, r * self.scale * e, top * self.scale, top * self.scale * e
        self.out.append(f'<path d="M{x0:.1f},{y0:.1f} A{rx:.1f},{ry:.1f} 0 0 0 {x1:.1f},{y1:.1f} L{x2:.1f},{y2:.1f} A{tx:.1f},{ty:.1f} 0 0 1 {x3:.1f},{y3:.1f} Z" fill="{self.barrel(color, k)}" stroke="{css(tone(color, k * 0.5))}" stroke-width="0.8"/>')
        if lid:
            self.ell(x, y + h, top, top * e, color, k * 1.2, flat=True)

    # Crystal: three facets and a tip that sits off the centre.
    def crystal(self, x, y, turn, w, h, color, core=None, k=1.0):
        c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))

        def p(a, b):
            return x + a * c + b * s, y - a * s + b * c
        u, neck = w / 2, h * 0.8
        tip = p(-u * 0.2, h)
        self.poly([p(-u * 0.7, 0), p(-u * 0.25, 0), p(-u * 0.35, neck * 0.96), p(-u, neck * 0.94)], color, k * 1.2)
        self.poly([p(-u * 0.25, 0), p(u * 0.4, 0), p(u * 0.5, neck * 0.94), p(-u * 0.35, neck * 0.96)], color, k)
        self.poly([p(u * 0.4, 0), p(u * 0.7, 0), p(u, neck), p(u * 0.5, neck * 0.94)], color, k * 0.66)
        self.poly([p(-u, neck * 0.94), p(-u * 0.35, neck * 0.96), tip], color, k * 1.4)
        self.poly([p(-u * 0.35, neck * 0.96), p(u * 0.5, neck * 0.94), tip], color, k * 1.14)
        self.poly([p(u * 0.5, neck * 0.94), p(u, neck), tip], color, k * 0.8)
        if core:
            self.line([p(0, h * 0.06), p(0, h * 0.76)], w * 0.14, core, 1.3, 0.9)

    # The mark of the game: a dark sun in a bright ring, with or without rays.
    def sun(self, x, y, r, ring, rays=8, disc=(12, 8, 20), lit=False):
        if lit:
            self.glow(x, y, r * 2.4, ring)
        for i in range(rays):
            a = i / rays * math.tau
            long = r * (1.5 if i % 2 == 0 else 1.28)
            self.poly([(x + math.cos(a - 0.12) * r, y + math.sin(a - 0.12) * r), (x + math.cos(a) * long, y + math.sin(a) * long), (x + math.cos(a + 0.12) * r, y + math.sin(a + 0.12) * r)], ring, 1, edge=False)
        self.ell(x, y, r, r, ring, 1.05, flat=True)
        self.ell(x, y, r * 0.8, r * 0.8, disc, 1, flat=True)

    def flame(self, x, y, w, h, color=(255, 146, 60)):
        self.glow(x, y + h * 0.4, h * 1.1, color, 0.5)
        for dx, s, c in ((-0.26, 0.62, color), (0.28, 0.7, color), (0, 1, color), (0.02, 0.58, (255, 226, 150))):
            a, b = x + dx * w, h * s
            u = w * 0.3 * s
            self.poly([(a - u, y), (a - u * 1.05, y + b * 0.3), (a - u * 0.35, y + b * 0.62), (a + u * 0.1, y + b), (a + u * 0.5, y + b * 0.56), (a + u * 1.05, y + b * 0.26), (a + u, y)], c, 1, edge=False)

    def svg(self):
        w, h = SIZE
        chips = "".join(f'<rect x="{16 + i * 30}" y="{h - 32}" width="26" height="18" rx="3" fill="{css(c)}" stroke="#0c0d12"/>' for i, c in enumerate(self.swatches))
        return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}"><defs><radialGradient id="bg" cx="0.36" cy="0.3" r="0.95"><stop offset="0" stop-color="#4c4f5f"/><stop offset="1" stop-color="#23242d"/></radialGradient>'
                + "".join(self.defs) + f'</defs><rect width="{w}" height="{h}" fill="url(#bg)"/>' + "".join(self.out) + chips
                + f'<text x="16" y="30" font-family="Georgia, serif" font-size="17" fill="#e8e2d4">{self.title}</text></svg>\n')
