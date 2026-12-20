params ["_unit", "_now", "_dt"];
private _axis = (inputAction "TurnRight") - (inputAction "TurnLeft");
private _frame = [
    _now, _dt, isTouchingGround _unit, velocity _unit, (_axis max -1) min 1,
    amm_slideHeld, amm_slideEdge, amm_jumpHeld, amm_press, getPosASL _unit
];
amm_slideEdge = false;
amm_press = -1;
_frame
