// Одна запись до воздействия, следующий кадр, далее не чаще 10 Гц и итог.
params ["_trace", "_now", "_pos", "_ground", "_measured", "_target", "_event"];
if (_event in ["jump", "slideJump", "hop", "probe"]) exitWith {
    diag_log format ["[AMM] launch event=%1 t=%2 v=%3 target=%4", _event, _now, _measured, _target];
    [_now, _pos, _now, _pos, 0, false, true]
};
if (_trace isEqualTo []) exitWith {[]};
_trace params ["_start", "_origin", "_prev", "_lastPos", "_peak", "_air", "_first"];
private _elapsed = _now - _start;
private _dt = _now - _prev;
if (_dt <= 0) exitWith {_trace};
private _dz = (_pos select 2) - (_origin select 2);
_peak = _peak max _dz;
_air = _air || !_ground;
private _done = _event in ["land", "failed", "impact", "slide"] || (_elapsed >= 10);
if (_first || (_dt >= 0.1) || _done) then {
    private _kind = ["sample", "next"] select _first;
    if (_done) then { _kind = [_event, "timeout"] select (_event == "") };
    diag_log format ["[AMM] trace %1 dt=%2 dxy=%3 dz=%4 peak=%5 ground=%6 air=%7 xy_mps=%8 v=%9 target=%10",
        _kind, _elapsed, _pos distance2D _origin, _dz, _peak, _ground, _air,
        (_pos distance2D _lastPos) / _dt, _measured, _target];
    _prev = _now;
    _lastPos = _pos;
};
if (_done) exitWith {[]};
[_start, _origin, _prev, _lastPos, _peak, _air, false]
