// Чистая функция. Результат — новое состояние, запрос скорости или [], событие.
params ["_state","_frame","_options"];
_frame params [
    "_now","_dt","_ground","_v","_axis","_slideHeld","_slideEdge","_jumpHeld","_press",
    ["_pos",[]],["_back",0],["_height",0],["_normal",[0,0,1]],["_wall",false]
];
_options params [
    "_minimum","_duration","_drag","_up","_boost","_hop","_window","_buffer",
    "_turn","_accel","_limit","_auto","_probe","_startBonus","_slideTurn","_groundDrag","_airDrag","_braking"
];
if (_dt < 0 || (_dt > 0.2)) exitWith {[[], [], "gap"]};
if (_dt == 0) exitWith {[_state, [], ""]};
_state params [
    ["_phase","ground"],["_since",_now],["_edgeAt",-1],["_owned",false],["_landAt",-1],
    ["_queued",-1],["_waitSlide",false],["_previous",[]],["_previousPos",[]],
    ["_carry",[]],["_launchZ",0],["_brakedAt",-1],["_expected",[]],["_armed",false]
];
private _speed = _v distance2D [0,0];
private _target = [];
private _event = "";
private _landed = false;
private _resume = [];
private _brake = _back * _braking;
_armed = _slideHeld && {_slideEdge || _armed};
if (_expected isEqualTo []) then { _expected = _previous };
private _active = _phase in ["slide","coast","landing"] || {_phase == "flight" && _owned};
if (_active && {[_phase,_expected,_v,_previousPos,_pos,_dt,_wall] call amm_fnc_impact}) exitWith {
    [["locked",_now,-1,false,-1,-1,false,_v,_pos], [], "impact"]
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
if (_phase in ["ground","slide","coast"] && {!_ground}) then {
    _phase = "flight";
    _edgeAt = -1;
    _owned = false;
    _landAt = -1;
    _event = "ledge";
    _waitSlide = false;
    _carry = [];
};

if (_phase in ["flight","landing"]) then {
    if (_ground) then {
        // Первый контакт можно принять лишь при непрерывном снижении.
        private _touch = false;
        if (_owned && (_speed >= 2) && {_now - _since > 0.1} && {_previousPos isNotEqualTo []}
            && {_pos isNotEqualTo []} && {(_previous select 2) < -0.5} && {(_v select 2) <= 0.1}) then {
            private _delta = _pos vectorDiff _previousPos;
            private _step = _expected vectorMultiply _dt;
            private _length = _step distance2D [0,0];
            _touch = (_delta select 2) <= 0.01 && {(_delta distance2D _step) <= 0.003 + 0.7 * _length}
                && {(_delta select 0) * (_v select 0) + (_delta select 1) * (_v select 1) > 0};
        };
        if (_edgeAt < 0 && {!_touch}) then {
            _edgeAt = _now;
            _carry = [];
        } else {
            if (_touch && (_phase == "landing") && {_now - _brakedAt < 0.23} && (_brake == 0)
                && {(_normal select 2) >= 0.999} && {abs ((_pos select 2) - _launchZ) <= 0.15}) then {
                _resume = _carry;
            };
            _landAt = [_edgeAt,_now] select (_edgeAt < 0);
            _carry = [];
            _edgeAt = -1;
            _phase = "ground";
            _landed = true;
            _event = "land";
            _waitSlide = false;
        };
    } else {
        _edgeAt = -1;
        if (_owned && {!_probe}) then {
            private _air = [_v,_dt,_airDrag,_brake] call amm_fnc_damp;
            if (_phase == "landing") then {
                if (_brake > 0 || {_now - _brakedAt >= 0.23}) then { _carry = [] };
                if (_carry isNotEqualTo []) then { _carry = [_carry,_dt,_airDrag,0] call amm_fnc_damp };
                if (_brake > 0 || (_airDrag > 0)) then { _target = _air };
            } else {
                if (_axis != 0 && (_speed > 0) && {_turn > 0 || (_accel > 0)}) then {
                    _air = [_air,_axis,_dt,_turn,[_accel,0] select (_brake > 0),_limit] call amm_fnc_steer;
                    _target = _air;
                };
                if (_brake > 0 || (_airDrag > 0)) then { _target = _air };
                if (_pos isNotEqualTo [] && {count _frame > 12}) then {
                    private _slow = [_air,_normal,_height,(_pos select 2) - _launchZ,_up,_dt] call amm_fnc_landing;
                    if (_slow isNotEqualTo []) then {
                        _target = _slow;
                        _carry = [_air,[]] select (_brake > 0);
                        _brakedAt = _now;
                        _phase = "landing";
                        _event = "approach";
                    };
                };
            };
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

if (_ground && {_phase in ["ground","slide","coast"]}) then {
    private _base = _v;
    private _entered = false;
    if (_phase == "slide") then {
        if (!_slideHeld || {_now - _since >= _duration} || (_speed < 0.8) || _probe) then {
            _event = ["release","timeout"] select _slideHeld;
            if (_speed < 0.8) then { _event = "slow" };
            _phase = "ground";
            _carry = [];
        } else {
            if (_carry isEqualTo []) then { _carry = _v };
            _base = [_carry,_dt,_drag,_brake] call amm_fnc_damp;
            _base = [_base,_axis,_dt,_slideTurn,0,_limit] call amm_fnc_steer;
            _base set [2,_v select 2];
            _carry = _base;
            _target = _base;
        };
    };
    if (!_probe && {_phase in ["ground","coast"]} && (_slideHeld) && {_armed || _landed}
        && (_speed >= _minimum) && {!_wall} && (_brake == 0)) then {
        _phase = "slide";
        _since = _now;
        _event = "slide";
        _armed = false;
        _entered = true;
    };
    private _ready = _queued >= 0 && {!_waitSlide || (_phase == "slide") || {_now - _queued >= _buffer}};
    private _repeat = !_probe && _landed && _auto && _jumpHeld;
    if (_ready || _repeat) then {
        private _bonus = 0;
        _event = "jump";
        if (_probe) then {
            _event = "probe";
        } else {
            if (_resume isNotEqualTo []) then { _base = _resume };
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
        if (_brake > 0 || (_wall)) then { _bonus = 0 };
        _target = [_base,_up,_bonus,_limit] call amm_fnc_impulse;
        _phase = "launch";
        _since = _now;
        _launchZ = _pos param [2,0];
        _edgeAt = -1;
        _owned = false;
        _landAt = -1;
        _queued = -1;
        _waitSlide = false;
        _carry = [];
        _brakedAt = -1;
    } else {
        if (_entered) then {
            _carry = [_v,_v select 2,_startBonus,_limit] call amm_fnc_impulse;
            _target = _carry;
        };
        if (!_probe && (_phase == "ground") && (_speed >= 1) && {!_wall}
            && {(_landed && _owned) || {_event in ["release","timeout"]}}) then {
            _phase = "coast";
            _since = _now;
        };
        if (_phase == "coast") then {
            if (_now - _since > 0.2 || (_speed < 1)) then {
                _phase = "ground";
                _event = "endCoast";
            } else {
                _target = [_v,_dt,_groundDrag,_brake] call amm_fnc_damp;
            };
        };
    };
};
[[_phase,_since,_edgeAt,_owned,_landAt,_queued,_waitSlide,_v,_pos,_carry,_launchZ,_brakedAt,_target,_armed],_target,_event]
