// Чистая функция. Возвращает [состояние, запрос скорости или [], событие].
params ["_state", "_frame", "_options"];
_frame params ["_now", "_dt", "_ground", "_v", "_axis", "_slideHeld", "_slideEdge", "_jumpHeld", "_press", ["_pos", []]];
_options params ["_minimum", "_duration", "_drag", "_up", "_boost", "_hop", "_window", "_buffer", "_turn", "_accel", "_limit", "_auto", "_probe"];
if (_dt < 0 || (_dt > 0.2)) exitWith {[[], [], "gap"]};
if (_dt == 0) exitWith {[_state, [], ""]};

_state params [
    ["_phase", "ground"], ["_since", _now], ["_edgeAt", -1],
    ["_owned", false], ["_landAt", -1], ["_queued", -1],
    ["_waitSlide", false], ["_previous", []], ["_previousPos", []]
];
private _speed = _v distance2D [0,0];
private _target = [];
private _event = "";
private _landed = false;

// Не подменяем замеры прогнозом и не возвращаем скорость после резкого торможения.
if (_previous isNotEqualTo [] && {_phase == "slide" || {_phase == "flight" && _owned}}) then {
    private _before = _previous distance2D [0,0];
    private _displaced = false;
    if (_previousPos isNotEqualTo [] && {_pos isNotEqualTo []}) then {
        private _offset = _pos vectorDiff _previousPos;
        private _expected = _previous vectorMultiply _dt;
        _displaced = (_offset distance2D _expected) > 0.5 + _before * _dt;
    };
    if (_displaced || {_before >= 2 && {_speed < _before * 0.6 || {
        (_v select 0) * (_previous select 0) + (_v select 1) * (_previous select 1) < 0
    }}}) then { _event = "impact" };
};
if (_event == "impact") exitWith {
    [["locked", _now, -1, false, -1, -1, false, _v, _pos], [], "impact"]
};

// Отрыв подтверждают два последовательных кадра без контакта.
if (_phase == "launch") then {
    if (_ground) then {
        _edgeAt = -1;
    } else {
        if (_edgeAt < 0) then { _edgeAt = _now } else {
            _phase = "flight";
            _edgeAt = -1;
            _owned = true;
            _event = "air";
        };
    };
    if (_phase == "launch" && {_now - _since >= 0.25}) then {
        _phase = "locked";
        _event = "failed";
        _queued = -1;
    };
};
if (_phase == "locked" && !_jumpHeld && _ground) then {
    _phase = "ground";
    _edgeAt = -1;
};
if (_phase in ["ground","slide"] && {!_ground}) then {
    _phase = "flight";
    _edgeAt = -1;
    _owned = false;
    _landAt = -1;
    _event = "ledge";
    _waitSlide = false;
};
if (_phase == "flight") then {
    if (_ground) then {
        // На первом касании движок ещё отдаёт скорость бега. При подтверждённом
        // снижении и непрерывном движении используем текущую скорость сразу.
        // При сомнении ждём второй контакт. Старый вектор не записываем.
        private _touch = false;
        if (_owned && (_speed >= 2) && {_now - _since > 0.1} && {_previousPos isNotEqualTo []}
            && {_pos isNotEqualTo []} && {(_previous select 2) < -0.5} && {(_v select 2) <= 0.1}) then {
            private _delta = _pos vectorDiff _previousPos;
            private _expected = _previous vectorMultiply _dt;
            private _length = _expected distance2D [0,0];
            _touch = (_delta select 2) <= 0.01 && {(_delta distance2D _expected) <= 0.003 + 0.7 * _length}
                && {(_delta select 0) * (_v select 0) + (_delta select 1) * (_v select 1) > 0};
        };
        if (_edgeAt < 0 && {!_touch}) then { _edgeAt = _now } else {
            _landAt = _edgeAt;
            if (_landAt < 0) then { _landAt = _now };
            _edgeAt = -1;
            _phase = "ground";
            _landed = true;
            _event = "land";
        };
    } else {
        _edgeAt = -1;
        if (_owned && {!_probe} && (_axis != 0) && (_speed > 0) && {_turn > 0 || (_accel > 0)}) then {
            _target = [_v, _axis, _dt, _turn, _accel, _limit] call amm_fnc_steer;
        };
    };
};

if (_press >= 0 && (_phase != "locked") && (_event != "failed")) then {
    _queued = _press;
    // На разбеге даём второму нажатию шанс превратить прыжок в комбинацию.
    _waitSlide = !_probe && (_phase == "ground") && !_landed && !_slideHeld
        && (_speed >= _minimum) && {_landAt < 0 || {_now - _landAt > _window}};
};
private _cutoff = [_now, _edgeAt] select (_edgeAt >= 0 && _ground);
if (_landed) then { _cutoff = _landAt };
if (!_waitSlide && (_queued >= 0) && {_cutoff - _queued > _buffer} && (_press < 0)) then { _queued = -1 };

if (_ground && {_phase in ["ground","slide"]}) then {
    private _base = _v;
    if (_phase == "slide") then {
        if (!_slideHeld || {_now - _since >= _duration} || (_speed < 2) || _probe) then {
            _phase = "ground";
            _event = "stop";
        } else {
            private _factor = exp (-_drag * _dt);
            _base = [(_v select 0) * _factor, (_v select 1) * _factor, _v select 2];
            _target = _base;
        };
    };
    if (!_probe && (_phase == "ground") && _slideHeld && {_slideEdge || _landed} && (_speed >= _minimum)) then {
        _phase = "slide";
        _since = _now;
        _event = "slide";
    };
    private _ready = _queued >= 0 && {!_waitSlide || (_phase == "slide") || {_now - _queued >= _buffer}};
    private _repeat = !_probe && _landed && _auto && _jumpHeld;
    if (_ready || _repeat) then {
        private _bonus = 0;
        _event = "jump";
        if (_probe) then {
            _event = "probe";
        } else {
            if (_phase == "slide") then {
                _bonus = _boost;
                _event = "slideJump";
            } else {
                if (_owned && (_landAt >= 0) && {_now - _landAt <= _window}) then {
                    _bonus = _hop;
                    _event = "hop";
                };
            };
        };
        _target = [_base, _up, _bonus, _limit] call amm_fnc_impulse;
        _phase = "launch";
        _since = _now;
        _edgeAt = -1;
        _owned = false;
        _landAt = -1;
        _queued = -1;
        _waitSlide = false;
    };
};

[[_phase, _since, _edgeAt, _owned, _landAt, _queued, _waitSlide, _v, _pos], _target, _event]
