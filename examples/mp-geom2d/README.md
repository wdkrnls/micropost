# mp-geom2d examples

These are the examples from `mp-geom2d` 1.4, copied from
`~/Projects/mp-geom2d/exemples/`, plus one MicroPost-specific showcase.
All 73 render with MicroPost's `figure` mode (MetaPost geometry + MicroTeX
`textext`/`TEX`/`btex` labels) using the adapted `geom2d*.mp` files embedded in
MicroPost's resources.

`make geom2d` renders every example as SVG into `build/examples/mp-geom2d/`;
`make geom2d-test` (or `ctest -R geom2d`) runs them all as a test.

| Directory | Files | Content |
|-----------|-------|---------|
| `cercles/` | 9 | circles, axes of similitude, Pappus chain, intersections |
| `coloriage/` | 1 | transparent colouring |
| `coniques/` | 7 | ellipses, hyperbolas, conic constructions |
| `construction/` | 3 | straightedge-and-compass constructions |
| `courbes/` | 12 | function curves, polar curves, parametric curves |
| `cubiques/` | 2 | `K001` cubic curves from data files |
| `divers/` | 9 | points, polygons, vectors, brachistochrone, epicycloid |
| `fonctions/` | 4 | function plots and annotations |
| `polaires/` | 8 | polar curves |
| `reperes/` | 3 | coordinate frames and axes |
| `svgnames/` | 1 | SVG colour-name palette |
| `transformations/` | 7 | rotations, similarities, Pythagoras tree |
| `triangles/` | 5 | triangle centres, pedal and cevian figures |
| `vecteur/` | 1 | vector arithmetic |
| `micropost-showcase.mp` | 1 | transparent fills + mixed prose/math `textext` labels |

Three upstream examples had small typos that make them fail even in classic
MetaPost; the copies here fix only the call sites:

- `divers/point.mp`: `PointDe(0.33333, T)` → `PointDe(T, 0.33333)` (arguments
  were reversed relative to the definition).
- `divers/polygone.mp`: `Barycentre(A, B, C, D, F)` (which needs weighted pairs)
  → `IsoBarycentre(A, B, C, D, F)`; and `CentrePolygone(Q1)` (not defined in
  v1.4) → `Centre(Q1)`.
- `divers/vecteurs.mp`: `SegmentToVecteur` → `SegmentTOVecteur` (the name in
  `geom2d-main.mp`).

`reperes/mptextmp.mp` is a one-line scratch fragment (`btex ... etex`), not a
figure, and is intentionally omitted. `K001-1.dat` and `K001-2.dat` are
embedded in MicroPost's resources next to the library files.
