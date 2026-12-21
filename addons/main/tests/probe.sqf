["vertical impulse", {
    [[[3,4,-2], 4.5] call amm_fnc_impulse, [3,4,4.5]] call hemtt_fnc_assertEq;
}] call hemtt_fnc_test;

["local takeoff trajectory", {
    // Встроенная пустая миссия HEMTT. Стрелок только для одиночного теста.
    if (isMultiplayer || {worldName != "VR"} || {!hasInterface}) exitWith {
        ["expected local HEMTT VR"] call hemtt_fnc_fail;
    };
    if (isNull player) then {
        private _group = createGroup west;
        private _actor = _group createUnit ["B_Soldier_VR_F", [3000,3000,0], [], 0, "NONE"];
        selectPlayer _actor;
    };
    sleep 1;
    private _unit = player;
    private _reason = [_unit] call amm_fnc_blocked;
    diag_log format ["[AMM] probe eligibility=%1 grounded=%2 stance=%3", _reason, isTouchingGround _unit, stance _unit];
    [_reason, ""] call hemtt_fnc_assertEq;
    if (_reason != "") exitWith {};
    waitUntil {sleep 0.05; isTouchingGround _unit};
    private _origin = getPosASL _unit;
    private _start = time;
    private _v = velocity _unit;
    private _target = [_v, 4.5] call amm_fnc_impulse;
    private _trace = [[], _start, _origin, true, _v, _target, "probe"] call amm_fnc_trace;
    [[_unit, _target] call amm_fnc_apply, "impulse rejected"] call hemtt_fnc_assert;
    private _air = false;
    private _landed = false;
    private _peak = 0;
    waitUntil {
        sleep 0.001;
        private _pos = getPosASL _unit;
        private _ground = isTouchingGround _unit;
        _peak = _peak max ((_pos select 2) - (_origin select 2));
        _air = _air || !_ground;
        _landed = _air && _ground;
        _trace = [_trace, time, _pos, _ground, velocity _unit, [], ["", "land"] select _landed] call amm_fnc_trace;
        _landed || {time - _start > 2}
    };
    diag_log format ["[AMM] VR height=%1 duration=%2 landed=%3", _peak, time - _start, _landed];
    [_air && _landed && (_peak > 0.1), "no confirmed flight and landing"] call hemtt_fnc_assert;
    sleep 0.5;
}] call hemtt_fnc_test;

["horizontal comparison in VR", {
    [!isMultiplayer && {worldName == "VR"} && {!isNull player}, "run complete probe suite"] call hemtt_fnc_assert;
    private _distances = [];
    {
        waitUntil { sleep 0.1; isTouchingGround player };
        sleep 0.4;
        private _frame = [1, 0.01, true, [0,7,0], 0, _x, _x, true, 1];
        private _options = call amm_fnc_options;
        _options set [7, 0];
        private _result = [[], _frame, _options] call amm_fnc_step;
        private _target = _result select 1;
        private _pos = getPosASL player;
        private _start = time;
        [[player, _target] call amm_fnc_apply, "ground impulse"] call hemtt_fnc_assert;
        waitUntil { time - _start >= 0.4 };
        private _distance = (getPosASL player) distance2D _pos;
        diag_log format ["[AMM] VR event=%1 target=%2 dt=%3 dxy=%4 v=%5", _result select 2, _target, time - _start, _distance, velocity player];
        _distances pushBack _distance;
    } forEach [false, true];
    sleep 1;
    [(_distances select 0) > 0 && {(_distances select 1) > 1.05 * (_distances select 0)}, str _distances] call hemtt_fnc_assert;
}] call hemtt_fnc_test;

["repeated jumps with measured landings", {
    [!isMultiplayer && {worldName == "VR"} && {!isNull player}] call hemtt_fnc_assert;
    waitUntil { sleep 0.1; isTouchingGround player };
    private _unit = player;
    private _cfg = call amm_fnc_options;
    private _state = [];
    private _start = time;
    private _last = time - 0.01;
    private _origin = getPosASL _unit;
    private _speeds = [];
    private _wasGround = true;
    private _initialDamage = damage _unit;
    // Задан только начальный разбег. Далее только реальные замеры VR и обычные функции AMM.
    waitUntil {
        private _now = time;
        private _dt = _now - _last;
        if (_dt > 0) then {
            private _first = _speeds isEqualTo [];
            private _v = velocity _unit;
            if (_first) then { _v = [0,7,0] };
            private _ground = isTouchingGround _unit;
            if (_ground && {!_wasGround}) then {
                diag_log format ["[AMM] VR contact v=%1 dt=%2 dxy=%3", _v, _dt, _origin distance2D _unit];
            };
            _wasGround = _ground;
            private _frame = [_now,_dt,_ground,_v,0,count _speeds < 5,_first,count _speeds < 5,[-1,_now] select _first,getPosASL _unit,0,(getPosATL _unit) select 2,[0,0,1],false];
            private _result = [_state,_frame,_cfg] call amm_fnc_step;
            _result params ["_next","_request","_event"];
            _state = _next;
            if (_request isNotEqualTo []) then {
                [[_unit,_request] call amm_fnc_apply] call hemtt_fnc_assert;
                if (_event in ["jump","slideJump","hop"]) then {
                    _speeds pushBack (_request distance2D [0,0]);
                    diag_log format ["[AMM] VR cycle=%1 t=%2 dxy=%3 measured=%4 request=%5 event=%6",count _speeds,_now - _start,_origin distance2D _unit,_v,_request,_event];
                };
            };
            _last = _now;
        };
        (count _speeds >= 5 && {isTouchingGround _unit} && {_state select 0 != "launch"}) || {_now - _start > 6}
    };
    sleep 0.3;
    [damage _unit,_initialDamage,"series landing damage"] call hemtt_fnc_assertEq;
    diag_log format ["[AMM] VR series requests=%1 dxy=%2", _speeds, _origin distance2D _unit];
    [count _speeds,5] call hemtt_fnc_assertEq;
    [(_speeds select 4) > (_speeds select 0), str _speeds] call hemtt_fnc_assert;
}] call hemtt_fnc_test;

["client lifecycle and stamina", {
    [!isMultiplayer && {worldName == "VR"} && {!isNull player}] call hemtt_fnc_assert;
    private _unit = player;
    diag_log format ["[AMM] VR focused=%1 blocked=%2 reason=%3", isGameFocused, call amm_fnc_uiBlocked, amm_reason];
    private _before = isStaminaEnabled _unit;
    [_unit,true] call amm_fnc_stamina;
    [!isStaminaEnabled _unit] call hemtt_fnc_assert;
    ["test"] call amm_fnc_reset;
    [isStaminaEnabled _unit, _before] call hemtt_fnc_assertEq;
    amm_jumpHeld = true;
    amm_slideHeld = true;
    amm_press = time;
    call amm_fnc_postInit;
    [amm_state,[]] call hemtt_fnc_assertEq;
    [amm_jumpHeld || amm_slideHeld || (amm_press >= 0),false] call hemtt_fnc_assertEq;
    [!isNil "amm_handler"] call hemtt_fnc_assert;
    sleep 0.5;
}] call hemtt_fnc_test;

["CBA callbacks HUD and one vertical launch", {
    [!isMultiplayer && {worldName == "VR"} && {!isNull player}] call hemtt_fnc_assert;
    [!(call amm_fnc_uiBlocked), "VR window does not have focus"] call hemtt_fnc_assert;
    private _category = "Advanced Momentum Movement";
    {
        _x params ["_name","_dik","_mods"];
        private _entry = [_category,_name] call CBA_fnc_getKeybind;
        [_entry select 5,[_dik,_mods],_name] call hemtt_fnc_assertEq;
    } forEach [
        ["amm_slideC",46,[false,false,false]],["amm_slideShiftC",46,[true,false,false]],
        ["amm_jump",57,[false,false,false]],["amm_sprintJump",57,[true,false,false]]
    ];
    private _display = uiNamespace getVariable ["amm_display", displayNull];
    [!isNull _display, "HUD missing"] call hemtt_fnc_assert;
    private _label = ctrlText (_display displayCtrl 7101);
    [_label != "", "empty HUD"] call hemtt_fnc_assert;
    private _jump = [_category,"amm_jump"] call CBA_fnc_getKeybind;
    amm_probe = true;
    amm_debug = true;
    sleep 0.2;
    private _begin = getPosASL player;
    private _t = time;
    [call (_jump select 3), "down event rejected"] call hemtt_fnc_assert;
    private _peak = 0;
    private _takes = 0;
    private _last = true;
    waitUntil {
        private _ground = isTouchingGround player;
        if (_last && {!_ground}) then { _takes = _takes + 1 };
        _last = _ground;
        _peak = _peak max (((getPosASL player) select 2) - (_begin select 2));
        time - _t > 2.1
    };
    call (_jump select 4);
    diag_log format ["[AMM] VR via CBA takes=%1 peak=%2 HUD=%3", _takes, _peak, _label];
    amm_probe = false;
    amm_debug = false;
    [_takes, 1] call hemtt_fnc_assertEq;
    [_peak > 0.1] call hemtt_fnc_assert;
    sleep 0.2;
    private _switch = [_category,"amm_toggle"] call CBA_fnc_getKeybind;
    call (_switch select 3);
    sleep 0.2;
    [amm_paused && {isNull (uiNamespace getVariable ["amm_display",displayNull])}] call hemtt_fnc_assert;
    call (_switch select 3);
    sleep 0.2;
    [!amm_paused && {amm_unit isEqualTo player}] call hemtt_fnc_assert;
}] call hemtt_fnc_test;

["VR stance compatibility", {
    [!isMultiplayer && {worldName == "VR"} && {!isNull player}] call hemtt_fnc_assert;
    private _unit = player;
    [([_unit] call amm_fnc_blocked) == ""] call hemtt_fnc_assert;
    call amm_fnc_shutdown;
    [_unit,true] call amm_fnc_pose;
    [!isNull amm_poseOwner, "unarmed slide"] call hemtt_fnc_assert;
    sleep 0.8;
    [toLowerANSI animationState _unit find "amovpsit" == 0, animationState _unit] call hemtt_fnc_assert;
    [_unit,false] call amm_fnc_pose;
    sleep 0.7;
    private _rifle = "arifle_MX_F";
    _unit addWeapon _rifle;
    _unit selectWeapon _rifle;
    sleep 1.5;
    [currentWeapon _unit, _rifle] call hemtt_fnc_assertEq;
    [_unit,true] call amm_fnc_pose;
    [!isNull amm_poseOwner, "rifle slide"] call hemtt_fnc_assert;
    sleep 0.8;
    diag_log format ["[AMM] VR slide stance=%1 rifle=%2", stance _unit, currentWeapon _unit];
    [toLowerANSI animationState _unit find "amovpsit" == 0, animationState _unit] call hemtt_fnc_assert;
    [currentWeapon _unit,_rifle] call hemtt_fnc_assertEq;
    [_unit,false] call amm_fnc_pose;
    sleep 1;
    [stance _unit,"STAND"] call hemtt_fnc_assertEq;
    [currentWeapon _unit,_rifle] call hemtt_fnc_assertEq;
    call amm_fnc_postInit;
}] call hemtt_fnc_test;

["CBA steady state repeated landings", {
    [!isMultiplayer && {worldName == "VR"} && {!isNull player}] call hemtt_fnc_assert;
    if (isNil "amm_handler") then {call amm_fnc_postInit};
    sleep 0.3;
    [!(call amm_fnc_uiBlocked), "VR window does not have focus"] call hemtt_fnc_assert;
    private _unit = player;
    private _category = "Advanced Momentum Movement";
    private _slide = [_category,"amm_slideShiftC"] call CBA_fnc_getKeybind;
    private _jump = [_category,"amm_sprintJump"] call CBA_fnc_getKeybind;
    private _start = time;
    private _origin = getPosASL _unit;
    amm_debug = true;
    // Подмена стартового разбега только в пустом VR. Все касания обрабатывает штатный PFH.
    call (_slide select 3);
    call (_jump select 3);
    private _frame = [_unit,time,0.01] call amm_fnc_sample;
    _frame set [3,[0,7,0]];
    private _initial = [[],_frame,call amm_fnc_options] call amm_fnc_step;
    [_initial select 2,"slideJump"] call hemtt_fnc_assertEq;
    amm_state = _initial select 0;
    [[_unit,_initial select 1] call amm_fnc_apply] call hemtt_fnc_assert;
    private _speeds = [];
    private _last = true;
    waitUntil {
        private _ground = isTouchingGround _unit;
        if (_last && {!_ground}) then { _speeds pushBack ((velocity _unit) distance2D [0,0]) };
        _last = _ground;
        count _speeds >= 5 || {time - _start > 6}
    };
    call (_jump select 4);
    call (_slide select 4);
    sleep 1.3;
    amm_debug = false;
    diag_log format ["[AMM] VR PFH measured=%1 dxy=%2",_speeds,_origin distance2D _unit];
    [count _speeds,5,str _speeds] call hemtt_fnc_assertEq;
    [(_speeds select 4) > (_speeds select 0), str _speeds] call hemtt_fnc_assert;
    [isTouchingGround _unit] call hemtt_fnc_assert;
    sleep 0.5;
}] call hemtt_fnc_test;

["VR swap and mission stamina ownership", {
    [!isMultiplayer && {worldName == "VR"} && {!isNull player}] call hemtt_fnc_assert;
    private _old = player;
    private _next = (group _old) createUnit ["B_Soldier_VR_F", [3050,3100,0], [], 0, "NONE"];
    sleep 0.3;
    amm_slideHeld = true;
    amm_jumpHeld = true;
    selectPlayer _next;
    sleep 0.6;
    [amm_unit, player] call hemtt_fnc_assertEq;
    [player,_next] call hemtt_fnc_assertEq;
    [!amm_slideHeld && !amm_jumpHeld && (amm_press < 0)] call hemtt_fnc_assert;
    [[_old] call amm_fnc_blocked,"locality"] call hemtt_fnc_assertEq;
    [isTouchingGround player] call hemtt_fnc_assert;
    // Внешняя смена настройки имитируется только в автономном тестовом профиле.
    amm_staminaMode = 1;
    sleep 0.15;
    [!isStaminaEnabled player] call hemtt_fnc_assert;
    player enableStamina true;
    sleep 0.2;
    [isStaminaEnabled player] call hemtt_fnc_assert;
    [amm_staminaConflict,player] call hemtt_fnc_assertEq;
    amm_staminaMode = 0;
    sleep 0.15;
    player enableStamina false;
    amm_staminaMode = 1;
    sleep 0.15;
    amm_staminaMode = 0;
    sleep 0.15;
    [!isStaminaEnabled player] call hemtt_fnc_assert;
    player enableStamina true;
}] call hemtt_fnc_test;
