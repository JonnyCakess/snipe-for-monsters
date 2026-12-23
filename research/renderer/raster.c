// Tiny software rasterizer for SFM world previews.
// input (binary, little-endian float32):
//   header: W H  cam(3) right(3) up(3) fwd(3) tanHalfFovY  sun(3)  skyTop(3) skyHor(3) fogDist  shadowOn
//   ntri, then ntri * 20 floats: v0 v1 v2 (9)  r g b a  flags  u0 v0 u1 v1 u2 v2
//   flags: 1 = studs, 2 = emissive (unlit), 4 = no shadow cast, 8 = gui overlay (depth bias), 16 = one-sided gui
// output: raw PPM to argv[2]
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>

typedef struct { float x, y, z; } v3;
typedef struct { v3 p[3]; float r, g, b, a; int flags; float uv[6]; } Tri;

static v3 V(float x, float y, float z) { v3 v = {x, y, z}; return v; }
static v3 sub(v3 a, v3 b) { return V(a.x - b.x, a.y - b.y, a.z - b.z); }
static float dot(v3 a, v3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static v3 cross(v3 a, v3 b) { return V(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x); }
static v3 norm(v3 a) { float m = sqrtf(dot(a, a)); return m > 0 ? V(a.x / m, a.y / m, a.z / m) : a; }

static int W, H;
static float *zbuf, *col;
static v3 camP, camR, camU, camF, sunD;
static float tanH, aspect;
static v3 skyTop, skyHor;
static float fogDist;
// v13 WP3 (optional extension, magic 7777 after the 26-float header): Lighting / Atmosphere approximation
//   keyTint(3) ambTint(3) fogStart fogK fogCol(3) fogMax  -> sun-lit term x keyTint, sky ambient x ambTint,
//   fog f = fogMax * (1 - exp(-max(0, z - fogStart) * fogK)) toward fogCol (Roblox Atmosphere StartDistance/Density)
static int ext = 0;
static v3 keyTint, ambTint, fogCol;
static float fogStart, fogK, fogMax;
// v18 (magic 7778): same 12 floats, but keyTint = sun energy and ambTint = shade energy, applied in LINEAR colour like the
// engine (clipped at 1): shows over-exposure (neon green), which the old sRGB version hid
static int lin = 0;
static float toLin(float c) { return c <= 0.04045f ? c / 12.92f : powf((c + 0.055f) / 1.055f, 2.4f); }
static float toSrgb(float c) { c = c > 1 ? 1 : c; return c <= 0.0031308f ? c * 12.92f : 1.055f * powf(c, 1 / 2.4f) - 0.055f; }
static int shadowOn;
// shadow map (orthographic from the sun)
#define SM 4096
static float *smap;
static v3 smR, smU, smF, smC;
static float smHalf;

typedef struct { float x, y, z, u, v; } CV; // camera-space vertex + uv

static float frac(float x) { return x - floorf(x); }

static float shadowAt(v3 wp, v3 n) {
	if (!shadowOn) return 1.0f;
	v3 q = V(wp.x + n.x * 0.15f, wp.y + n.y * 0.15f, wp.z + n.z * 0.15f);
	v3 d = sub(q, smC);
	float sx = dot(d, smR), sy = dot(d, smU), sz = dot(d, smF);
	int ix = (int)((sx / smHalf * 0.5f + 0.5f) * SM), iy = (int)((sy / smHalf * 0.5f + 0.5f) * SM);
	if (ix < 0 || iy < 0 || ix >= SM || iy >= SM) return 1.0f;
	float z = smap[iy * SM + ix];
	return (sz > z + 0.35f) ? 0.0f : 1.0f;
}

static void sky(float dy, float *o) {
	float t = dy < 0 ? 0 : (dy > 1 ? 1 : dy);
	t = powf(t, 0.6f);
	o[0] = skyHor.x + (skyTop.x - skyHor.x) * t;
	o[1] = skyHor.y + (skyTop.y - skyHor.y) * t;
	o[2] = skyHor.z + (skyTop.z - skyHor.z) * t;
}

// rasterize a camera-space polygon (already near-clipped) of a triangle
static void rasterTri(CV *a, CV *b, CV *c, Tri *t, v3 n, int pass) {
	float sx[3], sy[3], iw[3], uu[3], vv[3];
	CV *vs[3] = {a, b, c};
	for (int i = 0; i < 3; i++) {
		float z = vs[i]->z;
		iw[i] = 1.0f / z;
		sx[i] = (vs[i]->x * iw[i] / (tanH * aspect) * 0.5f + 0.5f) * W;
		sy[i] = (0.5f - vs[i]->y * iw[i] / tanH * 0.5f) * H;
		uu[i] = vs[i]->u * iw[i];
		vv[i] = vs[i]->v * iw[i];
	}
	float area = (sx[1] - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (sy[1] - sy[0]);
	if (fabsf(area) < 1e-9f) return;
	int x0 = (int)floorf(fminf(sx[0], fminf(sx[1], sx[2]))), x1 = (int)ceilf(fmaxf(sx[0], fmaxf(sx[1], sx[2])));
	int y0 = (int)floorf(fminf(sy[0], fminf(sy[1], sy[2]))), y1 = (int)ceilf(fmaxf(sy[0], fmaxf(sy[1], sy[2])));
	if (x0 < 0) x0 = 0; if (y0 < 0) y0 = 0; if (x1 > W - 1) x1 = W - 1; if (y1 > H - 1) y1 = H - 1;
	// world-space data for lighting
	float ndl = dot(n, sunD);
	int emiss = t->flags & 2, studs = t->flags & 1, gui = t->flags & 8;
	float bias = gui ? 0.004f : 0.0f;
	// world position from camera-space: wp = camP + R*x + U*y + F*z
	for (int y = y0; y <= y1; y++) {
		float py = y + 0.5f;
		for (int x = x0; x <= x1; x++) {
			float px = x + 0.5f;
			float w0 = ((sx[1] - px) * (sy[2] - py) - (sx[2] - px) * (sy[1] - py)) / area;
			float w1 = ((sx[2] - px) * (sy[0] - py) - (sx[0] - px) * (sy[2] - py)) / area;
			float w2 = 1.0f - w0 - w1;
			if (w0 < -1e-5f || w1 < -1e-5f || w2 < -1e-5f) continue;
			float iz = w0 * iw[0] + w1 * iw[1] + w2 * iw[2];
			float z = 1.0f / iz;
			int idx = y * W + x;
			float zt = z * (1.0f - bias);
			if (zt >= zbuf[idx]) continue;
			if (pass == 0) zbuf[idx] = zt;
			float r = t->r, g = t->g, bcol = t->b;
			float u = (w0 * uu[0] + w1 * uu[1] + w2 * uu[2]) * z;
			float v = (w0 * vv[0] + w1 * vv[1] + w2 * vv[2]) * z;
			float cx = ((px / W) - 0.5f) * 2 * tanH * aspect * z, cy = (0.5f - py / H) * 2 * tanH * z;
			v3 wp = V(camP.x + camR.x * cx + camU.x * cy + camF.x * z, camP.y + camR.y * cx + camU.y * cy + camF.y * z,
			          camP.z + camR.z * cx + camU.z * cy + camF.z * z);
			if (studs) {
				// Roblox modern stud: small rounded square with light upper-left and dark lower-right rim
				float fu = frac(u) - 0.5f, fv = frac(v) - 0.5f;
				float pixStud = (float)H / (2 * tanH * z); // pixels per stud
				if (pixStud > 3.0f) {
					float m = fmaxf(fabsf(fu), fabsf(fv));
					float k = 1.0f;
					float fade = fminf(1.0f, (pixStud - 3.0f) / 6.0f);
					if (m > 0.20f && m < 0.27f) {
						k = (fu + fv < 0) ? 1.07f : 0.86f;
					}
					k = 1.0f + (k - 1.0f) * fade;
					r *= k; g *= k; bcol *= k;
				}
			}
			float lr, lg, lb;
			if (emiss) {
				lr = r; lg = g; lb = bcol;
			} else {
				float sh = ndl > 0 ? shadowAt(wp, n) : 0.0f;
				float diff = (ndl > 0 ? ndl : 0) * (0.62f * sh + 0.0f);
				float amb = 0.50f + 0.14f * n.y; // sky ambient from above
				if (lin) {
					float d = ndl > 0 ? ndl * sh : 0, a = 0.85f + 0.15f * n.y;
					lr = toSrgb(toLin(r) * (a * ambTint.x + d * keyTint.x));
					lg = toSrgb(toLin(g) * (a * ambTint.y + d * keyTint.y));
					lb = toSrgb(toLin(bcol) * (a * ambTint.z + d * keyTint.z));
				} else if (ext) {
					lr = r * (amb * ambTint.x + diff * keyTint.x);
					lg = g * (amb * ambTint.y + diff * keyTint.y);
					lb = bcol * (amb * ambTint.z + diff * keyTint.z);
				} else {
					float L = amb + diff;
					lr = r * L * 1.02f; lg = g * L * 1.0f; lb = bcol * L * 0.97f;
				}
			}
			// haze
			float f, sc[3];
			if (ext) {
				float dz = z - fogStart;
				f = dz > 0 ? fogMax * (1.0f - expf(-dz * fogK)) : 0.0f;
				sc[0] = fogCol.x; sc[1] = fogCol.y; sc[2] = fogCol.z;
			} else {
				f = (1.0f - expf(-z / fogDist)) * 0.85f;
				sky(0.05f, sc);
			}
			lr = lr * (1 - f) + sc[0] * f; lg = lg * (1 - f) + sc[1] * f; lb = lb * (1 - f) + sc[2] * f;
			float *o = col + idx * 3;
			if (pass == 0) { o[0] = lr; o[1] = lg; o[2] = lb; }
			else { float a = t->a; o[0] = o[0] * (1 - a) + lr * a; o[1] = o[1] * (1 - a) + lg * a; o[2] = o[2] * (1 - a) + lb * a; }
		}
	}
}

static CV toCam(v3 p, float u, float v) {
	v3 d = sub(p, camP);
	CV c = {dot(d, camR), dot(d, camU), dot(d, camF), u, v};
	return c;
}
static CV lerpCV(CV a, CV b, float t) {
	CV c = {a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t, a.u + (b.u - a.u) * t, a.v + (b.v - a.v) * t};
	return c;
}

static void drawTri(Tri *t, int pass) {
	v3 n = norm(cross(sub(t->p[1], t->p[0]), sub(t->p[2], t->p[0])));
	CV in[3];
	for (int i = 0; i < 3; i++) in[i] = toCam(t->p[i], t->uv[i * 2], t->uv[i * 2 + 1]);
	// backface: camera-space normal
	v3 toV = sub(t->p[0], camP);
	if (dot(n, toV) > 0) {
		if (!(t->flags & 8) && t->a >= 0.999f) return; // closed solids: cull
		if (t->flags & 16) return; // v8: SurfaceGui quads are one-sided (never drawn mirrored from behind)
		n = V(-n.x, -n.y, -n.z);
	}
	const float NEAR = 0.3f;
	CV poly[4]; int np = 0;
	for (int i = 0; i < 3; i++) {
		CV a = in[i], b = in[(i + 1) % 3];
		int ina = a.z > NEAR, inb = b.z > NEAR;
		if (ina) poly[np++] = a;
		if (ina != inb) poly[np++] = lerpCV(a, b, (NEAR - a.z) / (b.z - a.z));
	}
	if (np < 3) return;
	// frustum reject
	int allL = 1, allR = 1, allU = 1, allD = 1;
	for (int i = 0; i < np; i++) {
		float lim = poly[i].z * tanH * aspect * 1.01f, limy = poly[i].z * tanH * 1.01f;
		if (poly[i].x > -lim) allL = 0; if (poly[i].x < lim) allR = 0;
		if (poly[i].y > -limy) allD = 0; if (poly[i].y < limy) allU = 0;
	}
	if (allL || allR || allU || allD) return;
	rasterTri(&poly[0], &poly[1], &poly[2], t, n, pass);
	if (np == 4) rasterTri(&poly[0], &poly[2], &poly[3], t, n, pass);
}

static void shadowTri(Tri *t) {
	float sx[3], sy[3], sz[3];
	for (int i = 0; i < 3; i++) {
		v3 d = sub(t->p[i], smC);
		sx[i] = (dot(d, smR) / smHalf * 0.5f + 0.5f) * SM;
		sy[i] = (dot(d, smU) / smHalf * 0.5f + 0.5f) * SM;
		sz[i] = dot(d, smF);
	}
	float area = (sx[1] - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (sy[1] - sy[0]);
	if (fabsf(area) < 1e-9f) return;
	int x0 = (int)floorf(fminf(sx[0], fminf(sx[1], sx[2]))), x1 = (int)ceilf(fmaxf(sx[0], fmaxf(sx[1], sx[2])));
	int y0 = (int)floorf(fminf(sy[0], fminf(sy[1], sy[2]))), y1 = (int)ceilf(fmaxf(sy[0], fmaxf(sy[1], sy[2])));
	if (x0 < 0) x0 = 0; if (y0 < 0) y0 = 0; if (x1 > SM - 1) x1 = SM - 1; if (y1 > SM - 1) y1 = SM - 1;
	for (int y = y0; y <= y1; y++)
		for (int x = x0; x <= x1; x++) {
			float px = x + 0.5f, py = y + 0.5f;
			float w0 = ((sx[1] - px) * (sy[2] - py) - (sx[2] - px) * (sy[1] - py)) / area;
			float w1 = ((sx[2] - px) * (sy[0] - py) - (sx[0] - px) * (sy[2] - py)) / area;
			float w2 = 1 - w0 - w1;
			if (w0 < 0 || w1 < 0 || w2 < 0) continue;
			float z = w0 * sz[0] + w1 * sz[1] + w2 * sz[2];
			if (z < smap[y * SM + x]) smap[y * SM + x] = z;
		}
}

static int cmpTri(const void *a, const void *b) {
	float da = *(float *)a, db = *(float *)b;
	return da < db ? 1 : (da > db ? -1 : 0);
}

int main(int argc, char **argv) {
	FILE *f = fopen(argv[1], "rb");
	float h[30];
	fread(h, 4, 26, f);
	W = (int)h[0]; H = (int)h[1];
	camP = V(h[2], h[3], h[4]); camR = V(h[5], h[6], h[7]); camU = V(h[8], h[9], h[10]); camF = V(h[11], h[12], h[13]);
	tanH = h[14]; sunD = norm(V(h[15], h[16], h[17]));
	skyTop = V(h[18], h[19], h[20]); skyHor = V(h[21], h[22], h[23]); fogDist = h[24]; shadowOn = (int)h[25];
	aspect = (float)W / H;
	int nt; fread(&nt, 4, 1, f);
	{
		float mg; memcpy(&mg, &nt, 4);
		if (mg == 7777.0f || mg == 7778.0f) {
			lin = mg == 7778.0f;
			float e[12]; fread(e, 4, 12, f);
			ext = 1;
			keyTint = V(e[0], e[1], e[2]); ambTint = V(e[3], e[4], e[5]);
			fogStart = e[6]; fogK = e[7]; fogCol = V(e[8], e[9], e[10]); fogMax = e[11];
			fread(&nt, 4, 1, f);
		}
	}
	Tri *tris = malloc(sizeof(Tri) * nt);
	float buf[20];
	for (int i = 0; i < nt; i++) {
		fread(buf, 4, 20, f);
		for (int k = 0; k < 3; k++) tris[i].p[k] = V(buf[k * 3], buf[k * 3 + 1], buf[k * 3 + 2]);
		tris[i].r = buf[9]; tris[i].g = buf[10]; tris[i].b = buf[11]; tris[i].a = buf[12];
		tris[i].flags = (int)buf[13];
		memcpy(tris[i].uv, buf + 14, 6 * 4);
	}
	fclose(f);
	zbuf = malloc(sizeof(float) * W * H); col = malloc(sizeof(float) * W * H * 3);
	for (int y = 0; y < H; y++) {
		float sc[3];
		float dy = (0.5f - (y + 0.5f) / H) * 2 * tanH;
		// approximate view elevation of the pixel row
		float e = (camF.y + camU.y * dy) / sqrtf(1 + dy * dy);
		sky(e * 2.5f, sc);
		for (int x = 0; x < W; x++) { zbuf[y * W + x] = 1e30f; memcpy(col + (y * W + x) * 3, sc, 12); }
	}
	if (shadowOn) {
		smap = malloc(sizeof(float) * SM * SM);
		for (int i = 0; i < SM * SM; i++) smap[i] = 1e30f;
		smF = V(-sunD.x, -sunD.y, -sunD.z);
		smR = norm(cross(smF, V(0, 1, 0))); smU = cross(smR, smF);
		smHalf = 160.0f;
		v3 c = V(camP.x + camF.x * 120, camP.y + camF.y * 120, camP.z + camF.z * 120);
		c.y = 6;
		smC = V(c.x - smF.x * 400, c.y - smF.y * 400, c.z - smF.z * 400);
		for (int i = 0; i < nt; i++) if (tris[i].a > 0.5f && !(tris[i].flags & (4 | 8 | 2))) shadowTri(&tris[i]);
	}
	// opaque
	int ntr = 0;
	for (int i = 0; i < nt; i++) if (tris[i].a >= 0.999f) drawTri(&tris[i], 0); else ntr++;
	// transparent, back to front
	float *order = malloc(sizeof(float) * 2 * (ntr + 1));
	int k = 0;
	for (int i = 0; i < nt; i++) if (tris[i].a < 0.999f && tris[i].a > 0.01f) {
		v3 c = V((tris[i].p[0].x + tris[i].p[1].x + tris[i].p[2].x) / 3, (tris[i].p[0].y + tris[i].p[1].y + tris[i].p[2].y) / 3, (tris[i].p[0].z + tris[i].p[1].z + tris[i].p[2].z) / 3);
		order[k * 2] = dot(sub(c, camP), camF); order[k * 2 + 1] = (float)i; k++;
	}
	qsort(order, k, sizeof(float) * 2, cmpTri);
	for (int i = 0; i < k; i++) drawTri(&tris[(int)order[i * 2 + 1]], 1);
	FILE *o = fopen(argv[2], "wb");
	fprintf(o, "P6\n%d %d\n255\n", W, H);
	unsigned char *px = malloc(W * H * 3);
	for (int i = 0; i < W * H * 3; i++) { float v = col[i]; v = v < 0 ? 0 : (v > 1 ? 1 : v); px[i] = (unsigned char)(powf(v, 1.0f) * 255 + 0.5f); }
	fwrite(px, 1, W * H * 3, o);
	fclose(o);
	return 0;
}
