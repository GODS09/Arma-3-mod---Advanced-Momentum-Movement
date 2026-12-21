// Брать материал только у рельефа. Для геометрии объекта поверхность под ним нерелевантна.
params ["_pos","_terrain"];
if (!_terrain || {!amm_materials}) exitWith {["default",1]};
private _type = surfaceType _pos;
private _env = toLowerANSI getText (configFile >> "CfgSurfaces" >> (_type select [1]) >> "soundEnviron");
private _factor = switch (_env) do {
    case "concrete";
    case "road";
    case "asphalt": {amm_hardDrag};
    case "grass";
    case "sand";
    case "forest": {amm_softDrag};
    default {1};
};
[_type,_factor]
