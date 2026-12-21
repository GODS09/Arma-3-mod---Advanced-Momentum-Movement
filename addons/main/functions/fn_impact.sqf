// Сравнение с последней командой (при её отсутствии — с последним замером).
params ["_phase","_prev","_v","_from","_pos","_dt","_wall"];
if (_wall) exitWith {true};
if (_prev isEqualTo []) exitWith {false};
private _s = _prev distance2D [0,0];
private _now = _v distance2D [0,0];
private _dot = (_prev select 0) * (_v select 0) + (_prev select 1) * (_v select 1);
private _controlled = _phase == "landing";
private _minimum = [0.6,0.88] select _controlled;
if (_s >= 1 && {_now < _s * _minimum || (_dot < 0) || {_controlled && {_dot < 0.96 * _s * _now || {_now > 1.12 * _s}}}}) exitWith {true};
if (_from isEqualTo [] || {_pos isEqualTo []}) exitWith {false};
private _offset = _pos vectorDiff _from;
private _expected = _prev vectorMultiply _dt;
private _error = _offset distance2D _expected;
private _travel = _s * _dt;
_error > 0.5 + _travel || {_travel > 0.003 && {
    (_offset distance2D [0,0]) < _travel * 0.3 || {_controlled && {_error > 0.004 + _travel * 0.45}}
}}
