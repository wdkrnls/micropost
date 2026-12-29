% Compatibility alias: mp-geom2d ships the SVG colour names as
% geom2d-svgnames.mp, and some of its examples write `input svgnames;`.
% geom2d.mp already loads the colour table, so only load it when missing.
if not known AliceBlue: input geom2d-svgnames fi;
endinput
