// [состояние, запрос или [], событие, подтверждённый контакт, сигнал серии].
// Для ранних отказов два последних флага отсутствуют, по умолчанию false.
params ["_state","_frame","_options"];
_frame params [
    "_now","_dt","_ground","_v","_axis","_slideHeld","_slideEdge","_jumpHeld","_press",
    ["_pos",[]],["_back",0],["_height",0],["_normal",[0,0,1]],["_wall",false],
    ["_factor",1],["_surface",""],["_cancel",false]
];
_options params [
    "_minimum","_duration","_drag","_up","_boost","_hop","_window","_buffer",
    "_turn","_accel","_limit","_auto","_probe","_startBonus","_slideTurn","_groundDrag","_airDrag","_braking",
    "_enabled","_downhill","_gravityScale","_minAngle","_startSlope","_autoSlide","_slideBuffer",
    "_resistance","_maxAngle","_stopSpeed"
];
if (_dt < 0 || (_dt > 0.2)) exitWith {[[], [], "gap"]};
if (_dt == 0) exitWith {[_state, [], ""]};
_state params [
    ["_phase","ground"],["_since",_now],["_edgeAt",-1],["_owned",false],["_landAt",-1],
    ["_queued",-1],["_waitSlide",false],["_previous",[]],["_previousPos",[]],
    ["_carry",[]],["_launchZ",0],["_brakedAt",-1],["_expected",[]],["_armed",false],
    ["_slideAt",-1],["_chain",false]
];
private _speed = _v distance2D [0,0];
private _target = [];
private _event = "";
private _landed = false;
private _resume = [];
private _brake = _back * _braking;
private _canSlide = _enabled && !_probe && !_cancel;
private _airborne = _phase in ["flight","launch","landing"];
if (!_canSlide) then { _slideAt = -1; _slideHeld = false };
if (_slideEdge && _airborne && _canSlide) then { _slideAt = _now };
_armed = _slideHeld && !_airborne && {_slideEdge || _armed};
private _slope = [_normal,_downhill,_gravityScale,_maxAngle] call amm_fnc_slope;
_slope params ["_angle","_azimuth","_gravity","_safe"];
private _steep = _downhill && _safe && (_gravityScale > 0) && (_angle + 0.001 >= _minAngle);
private _sustain = _steep && (_brake <= 0);
private _horn = false;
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
// На наклонной геометрии isTouchingGround может пропасть.
// Допускаем только непрерывное движение вдоль измеренной опоры.
// Такой контакт не создаёт события посадки и не пополняет импульс.
if (_phase == "slide" && !_ground && _safe && (_height < 0.012) && (count _frame > 12)
    && (_angle > 0.1) && {abs (_v vectorDotProduct _normal) < 0.35}
    && {_previousPos isNotEqualTo []} && {_pos isNotEqualTo []}
    && {abs ((_pos vectorDiff _previousPos) vectorDotProduct _normal) < 0.012}) then {
    _ground = true;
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
    _waitSlide = _canSlide && (_phase == "ground") && !_landed && !_slideHeld
        && (_speed >= _minimum) && {_landAt < 0 || {_now - _landAt > _window}};
};
private _cutoff = [_now, _edgeAt] select (_edgeAt >= 0 && _ground);
if (_landed) then { _cutoff = _landAt };
if (!_waitSlide && (_queued >= 0) && {_cutoff - _queued > _buffer} && (_press < 0)) then { _queued = -1 };

if (_ground && {_phase in ["ground","slide","coast"]}) then {
    private _buffered = _landed && (_slideBuffer > 0) && (_slideAt >= 0) && {_now - _slideAt <= _slideBuffer};
    if (_landed) then { _slideAt = -1 };
    private _want = (_slideHeld && {_armed || {_landed && _autoSlide}}) || _buffered;
    private _base = _v;
    private _entered = false;
    if (_phase == "slide") then {
        if (_carry isEqualTo []) then { _carry = _v };
        private _timeout = (_duration > 0) && {_now - _since >= _duration};
        private _slow = (vectorMagnitude _carry < _stopSpeed) && !_sustain;
        if (!_slideHeld || _timeout || _slow || !_safe || !_canSlide) then {
            _event = "release";
            if (_timeout) then { _event = "timeout" };
            if (_slow) then { _event = "slow" };
            if (!_safe) then { _event = "slopeLimit" };
            _phase = "ground";
            _carry = [];
            _want = false;
        } else {
            _base = [_carry,_normal,_gravity,_dt,_axis,_brake,_drag * _factor,_resistance,_slideTurn,_limit] call amm_fnc_slide;
            _carry = _base;
            _target = _base;
        };
    };
    if (_canSlide && _want && _safe && !_wall && (_brake == 0)
        && {_phase in ["ground","coast"]} && {_speed >= _minimum || {_steep && _startSlope}}) then {
        _phase = "slide";
        _since = _now;
        _event = "slide";
        _armed = false;
        _entered = true;
    };
    private _ready = _queued >= 0 && {!_waitSlide || (_phase == "slide") || {_now - _queued >= _buffer}};
    private _repeat = !_probe && _landed && _auto && _jumpHeld;
    // Только переход из подтверждённого полёта AMM. Включает последнюю посадку серии.
    private _rebound = _landed && _owned && !_probe && {_repeat || _ready};
    _horn = _landed && _owned && !_probe && {_chain || _rebound};
    if (_landed) then { _chain = false };
    if (_ready || _repeat) then {
        _chain = _rebound || {_event != "slide" && _owned && (_landAt >= 0) && {_now - _landAt <= _window}};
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
            // Убираем остаточную вертикальную скорость от касания. При старте с места
            // первый шаг полностью задаёт гравитация. При немедленном прыжке он пропускается.
            private _entry = [_v,_resume] select (_resume isNotEqualTo []);
            private _tangent = [_entry select 0,_entry select 1,0];
            _tangent set [2,-(_tangent vectorDotProduct _normal) / (_normal select 2)];
            // Переносим измеренную скорость в плоскость, не создавая энергию
            // из компоненты падения или при входе с плоской земли на крутой уклон.
            private _s = vectorMagnitude _tangent;
            private _available = [vectorMagnitude _entry,_entry distance2D [0,0]] select _landed;
            if (_s > _available && (_s > 0.001)) then {
                _tangent = _tangent vectorMultiply (_available / _s);
                _s = _available;
            };
            if (_s > 0.001 && (_speed >= _minimum)) then {
                private _max = _s * (1 + _startBonus);
                if (_limit >= 0) then { _max = _max min (_limit max _s) };
                _tangent = _tangent vectorMultiply (_max / _s);
            };
            _carry = _tangent;
            if (_speed < _minimum) then {
                _carry = [_carry,_normal,_gravity,_dt,0,0,_drag * _factor,_resistance,0,_limit] call amm_fnc_slide;
            };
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
[[_phase,_since,_edgeAt,_owned,_landAt,_queued,_waitSlide,_v,_pos,_carry,_launchZ,_brakedAt,_target,_armed,_slideAt,_chain],_target,_event,_landed,_horn]
