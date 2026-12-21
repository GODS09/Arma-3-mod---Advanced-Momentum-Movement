params ["_unit", "_now", "_dt"];
private _axis = (inputAction "TurnRight") - (inputAction "TurnLeft");
private _v = velocity _unit;
private _pos = getPosASL _unit;
private _phase = amm_state param [0,"ground"];
private _ground = isTouchingGround _unit;
private _floor = [0,[0,0,1]];
private _wall = false;
if (amm_debug || {_phase in ["flight","landing"]}) then {
    _floor = [_unit,_pos] call amm_fnc_surface;
};
if (amm_slideHeld || {_phase in ["slide","landing","coast"]} || {_phase == "flight" && {(_floor select 0) < 0.8}}) then {
    private _h = [_v select 0,_v select 1,0];
    private _ahead = (vectorNormalized _h) vectorMultiply (0.45 + (vectorMagnitude _h) * _dt);
    _wall = [0.22,0.95] findIf {
        private _from = _pos vectorAdd [0,0,_x];
        lineIntersects [_from, _from vectorAdd _ahead, _unit]
    } >= 0;
};
private _frame = [
    _now, _dt, _ground, _v, (_axis max -1) min 1,
    amm_slideHeld, amm_slideEdge, amm_jumpHeld, amm_press, _pos,
    (inputAction "MoveBack") min 1, _floor select 0, _floor select 1, _wall
];
amm_slideEdge = false;
amm_press = -1;
_frame
