// Ближайшая опора, включая крыши и настилы. Координаты ASL.
params ["_unit","_pos"];
private _hits = lineIntersectsSurfaces [
    _pos vectorAdd [0,0,0.15], _pos vectorDiff [0,0,4], _unit, objNull, true, 1, "GEOM", "NONE"
];
if (_hits isEqualTo []) exitWith {[(getPosATL _unit) select 2,surfaceNormal _pos,true]};
(_hits select 0) params ["_point","_normal","_object"];
[((_pos select 2) - (_point select 2)) max 0,_normal,isNull _object]
