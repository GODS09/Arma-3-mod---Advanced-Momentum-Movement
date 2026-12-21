// Эти проверки вызывают производственные функции SQF с заданными снимками.
["settings and client startup", {
    [hasInterface && {isServer} && {!isDedicated}, "SP host"] call hemtt_fnc_assert;
    [!isNil "amm_handler" && {!isNil "amm_registered"}, "CBA startup"] call hemtt_fnc_assert;
    private _cfg = call amm_fnc_options;
    private _defaults = [10/3.6,0,0.15,4.5,0.2,0.06,0.16,0.12,85,1.2,150/3.6];
    {
        [abs ((_cfg select _forEachIndex) - _x) < 0.001, str _cfg] call hemtt_fnc_assert;
    } forEach _defaults;
    [_cfg select [11,2], [true,false]] call hemtt_fnc_assertEq;
    [amm_enabled && amm_showSpeed && !amm_debug && (amm_staminaMode == 0)] call hemtt_fnc_assert;
}] call hemtt_fnc_test;

["M1 impulse and cap", {
    {
        _x params ["_start", "_bonus", "_limit", "_expected"];
        private _v = [[0,_start,-5],4.5,_bonus,_limit] call amm_fnc_impulse;
        [abs ((_v select 1) - _expected) < 0.01, str _v] call hemtt_fnc_assert;
        [_v select 2, 4.5] call hemtt_fnc_assertEq;
    } forEach [[0,0.15,-1,0],[10,0.15,-1,11.5],[41,0.15,150/3.6,41.667],[45,0.15,150/3.6,45],[45,0.15,-1,51.75]];
    private _v = [0,7,0];
    for "_i" from 1 to 5 do { _v = [_v,4.5,0.15,-1] call amm_fnc_impulse };
    [abs ((_v select 1) - 14.08) < 0.01, str _v] call hemtt_fnc_assert;
}] call hemtt_fnc_test;

["M1 M2 friction jump and air across frame rates", {
    private _options = call amm_fnc_options;
    _options set [25,0];
    {
        private _dt = 1 / _x;
        private _v = [0,10,-1];
        private _entry = [[], [0,_dt,true,_v,0,true,true,false,-1], _options] call amm_fnc_step;
        private _state = _entry select 0;
        _v = _entry select 1;
        [abs ((_v select 1) - 11) < 0.001] call hemtt_fnc_assert;
        for "_i" from 1 to (_x / 2) do {
            private _step = [_state,[_i * _dt,_dt,true,_v,0,true,false,false,-1],_options] call amm_fnc_step;
            _state = _step select 0;
            _v = _step select 1;
        };
        [abs ((_v select 1) - 10.205) < 0.01, str _v] call hemtt_fnc_assert;
        [_v select 2, 0] call hemtt_fnc_assertEq;
        private _jump = [_v, 4.5, 0.20] call amm_fnc_impulse;
        [abs ((_jump select 1) - 12.246) < 0.01, str _jump] call hemtt_fnc_assert;
        _v = [0,10,2];
        for "_j" from 1 to _x do { _v = [_v,1,_dt,85,1.2,-1] call amm_fnc_steer };
        [abs ((_v distance2D [0,0]) - 11.2) < 0.01, str _v] call hemtt_fnc_assert;
        [abs ((_v select 0) - 11.2 * sin 85) < 0.01, "right turn"] call hemtt_fnc_assert;
        [_v select 2, 2] call hemtt_fnc_assertEq;
    } forEach [30,60,120];
    [[[0,0,4],-1,0.1,85,1.2,-1] call amm_fnc_steer, [0,0,4]] call hemtt_fnc_assertEq;
    [[[0,7,4],0,0.1,85,1.2,-1] call amm_fnc_steer, [0,7,4]] call hemtt_fnc_assertEq;
    private _left = [[0,45,4],-1,0.1,85,1.2,150/3.6] call amm_fnc_steer;
    [(_left select 0) < 0 && {abs ((_left distance2D [0,0]) - 45) < 0.01}] call hemtt_fnc_assert;
}] call hemtt_fnc_test;

["M3 contact debounce and priority", {
    private _options = call amm_fnc_options;
    private _state = [];
    private _events = [];
    private _v = [0,7,0];
    {
        private _t = _forEachIndex * 0.02;
        private _press = [-1,0] select (_forEachIndex == 0);
        private _result = [_state,[_t,0.02,_x,_v,0,true,_forEachIndex == 0,true,_press],_options] call amm_fnc_step;
        _state = _result select 0;
        if ((_result select 1) isNotEqualTo []) then {
            _v = _result select 1;
            _events pushBack (_result select 2);
        };
    } forEach [true,true,false,true,false,false,false,true,false,true,true,true,true];
    [_events,["slideJump","slideJump"]] call hemtt_fnc_assertEq;
    [abs ((_v select 1) - 7 * 1.2 ^ 2) < 0.01] call hemtt_fnc_assert;
}] call hemtt_fnc_test;

["M3 buffer auto and ledge", {
    private _cfg = call amm_fnc_options;
    {
        _x params ["_own", "_queued", "_auto", "_expected"];
        _cfg set [11,_auto];
        private _state = ["flight",0,1,_own,-1,_queued,false,[0,7,0]];
        private _result = [_state,[1.02,0.02,true,[0,7,0],0,false,false,true,-1],_cfg] call amm_fnc_step;
        [_result select 2, _expected] call hemtt_fnc_assertEq;
    } forEach [
        [true,0.90,false,"hop"], [true,0.75,false,"land"],
        [true,-1,false,"land"], [true,-1,true,"hop"], [false,-1,true,"jump"]
    ];
    private _v = [0,7,0];
    private _pressed = [[],[1,0.01,true,_v,0,false,false,true,1],_cfg] call amm_fnc_step;
    [_pressed select 1, []] call hemtt_fnc_assertEq;
    private _combo = [_pressed select 0,[1.06,0.06,true,_v,0,true,true,true,-1],_cfg] call amm_fnc_step;
    [_combo select 2, "slideJump"] call hemtt_fnc_assertEq;
    private _plain = [_pressed select 0,[1.13,0.13,true,_v,0,false,false,false,-1],_cfg] call amm_fnc_step;
    [_plain select 2, "jump"] call hemtt_fnc_assertEq;
}] call hemtt_fnc_test;

["M3 failed launch pause gap and collision", {
    private _cfg = call amm_fnc_options;
    private _v = [0,7,0];
    private _frame = [1,0.02,true,_v,0,true,true,true,1];
    private _state = ([[],_frame,_cfg] call amm_fnc_step) select 0;
    _frame set [1,0];
    [[_state,_frame,_cfg] call amm_fnc_step, [_state,[],""]] call hemtt_fnc_assertEq;
    _frame set [1,0.21];
    [[_state,_frame,_cfg] call amm_fnc_step, [[],[],"gap"]] call hemtt_fnc_assertEq;
    private _failed = [_state,[1.26,0.1,true,_v,0,true,false,true,-1],_cfg] call amm_fnc_step;
    [_failed select 2, "failed"] call hemtt_fnc_assertEq;
    private _locked = [_failed select 0,[1.3,0.04,true,_v,0,true,false,true,-1],_cfg] call amm_fnc_step;
    [_locked select 1, []] call hemtt_fnc_assertEq;
    private _hit = [["flight",0,-1,true,-1,-1,false,_v],[1,0.02,false,[0,1,-1],1,false,false,false,-1],_cfg] call amm_fnc_step;
    [_hit select 1, []] call hemtt_fnc_assertEq;
    [_hit select 2, "impact"] call hemtt_fnc_assertEq;
}] call hemtt_fnc_test;

["M3 continuous landing and discontinuity", {
    private _cfg = call amm_fnc_options;
    private _air = ["flight",0,-1,true,-1,-1,false,[0,8,-4],[0,1,0.06]];
    private _frame = [1,0.02,true,[0,7.9,-1],0,true,false,true,-1,[0,1.16,0]];
    private _step = [_air,_frame,_cfg] call amm_fnc_step;
    [_step select 2,"slideJump"] call hemtt_fnc_assertEq;
    [abs (((_step select 1) select 1) - 7.9 * 1.2) < 0.001] call hemtt_fnc_assert;
    _frame set [9,[0,0,0]];
    private _correction = [_air,_frame,_cfg] call amm_fnc_step;
    [_correction select 1,[]] call hemtt_fnc_assertEq;
    [_correction select 2,"impact"] call hemtt_fnc_assertEq;
    private _held = [_correction select 0,_frame,_cfg] call amm_fnc_step;
    [_held select 1,[]] call hemtt_fnc_assertEq;
    _frame set [3,[0,0,0]];
    private _stopped = [_air,_frame,_cfg] call amm_fnc_step;
    [_stopped select 1,[]] call hemtt_fnc_assertEq;
}] call hemtt_fnc_test;

["M3 slide release timeout and no ordinary run write", {
    private _cfg = call amm_fnc_options;
    private _frame = [1,0.02,true,[0,8,0],0,false,false,false,-1];
    private _run = [[],_frame,_cfg] call amm_fnc_step;
    [_run select 1,[]] call hemtt_fnc_assertEq;
    private _released = [["slide",0.9],_frame,_cfg] call amm_fnc_step;
    [_released select 2,"release"] call hemtt_fnc_assertEq;
    _frame set [5,true];
    _frame set [0,1.55];
    _cfg set [1,1.5];
    private _expired = [["slide",0],_frame,_cfg] call amm_fnc_step;
    [_expired select 2,"timeout"] call hemtt_fnc_assertEq;
    private _again = [_expired select 0,_frame,_cfg] call amm_fnc_step;
    [(_again select 0) select 0,"coast"] call hemtt_fnc_assertEq;
}] call hemtt_fnc_test;

["M2 braking turning and friction 30 60 120", {
    private _cfg = call amm_fnc_options;
    {
        private _dt = 1 / _x;
        private _v = [0,12,-2];
        private _flight = [0,12,-2];
        private _turn = [0,12,0];
        private _ground = [0,12,0];
        for "_i" from 1 to _x do {
            _v = [_v,_dt,0.15,4] call amm_fnc_damp;
            _turn = [_turn,1,_dt,65,0,-1] call amm_fnc_steer;
            _flight = [_flight,_dt,0.5,0] call amm_fnc_damp;
            _ground = [_ground,_dt,2,0] call amm_fnc_damp;
        };
        [abs ((_v select 1) - (12 * exp (-0.15) - 4 * (1 - exp (-0.15)) / 0.15)) < 0.01,str _v] call hemtt_fnc_assert;
        [abs ((_turn select 0) - 12 * sin 65) < 0.01] call hemtt_fnc_assert;
        [abs ((_flight select 1) - 12 * exp (-0.5)) < 0.01] call hemtt_fnc_assert;
        [abs ((_ground select 1) - 12 * exp (-2)) < 0.01] call hemtt_fnc_assert;
        [_v select 2,-2] call hemtt_fnc_assertEq;
        diag_log format ["[AMM] RATE fps=%1 brake=%2 air=%3 ground=%4 turn=%5",_x,_v,_flight,_ground,_turn];
    } forEach [30,60,120];
    [[[0,1,-3],0.1,0,14] call amm_fnc_damp,[0,0,-3]] call hemtt_fnc_assertEq;
    private _air = ["flight",0,-1,true,-1,-1,false,[0,8,-1]];
    private _frame = [0.4,0.1,false,[0,8,-2],0,false,false,false,-1,[],1];
    private _step = [_air,_frame,_cfg] call amm_fnc_step;
    [abs (((_step select 1) select 1) - 6.6) < 0.01,str _step] call hemtt_fnc_assert;
    _frame set [10,0];
    [([_air,_frame,_cfg] call amm_fnc_step) select 1,[]] call hemtt_fnc_assertEq;
}] call hemtt_fnc_test;

["M3 landing continuity and wall signal", {
    private _cfg = call amm_fnc_options;
    private _air = ["flight",0,-1,true,-1,-1,false,[0,16,-4],[0,0,0.142]];
    private _frame = [0.88,0.02,false,[0,16,-4],0,false,false,true,-1,[0,0.32,0.062],0,0.062,[0,0,1],false];
    private _landing = [_air,_frame,_cfg] call amm_fnc_step;
    [_landing select 2,"approach"] call hemtt_fnc_assertEq;
    [_landing select 1,[0,8.5,-4]] call hemtt_fnc_assertEq;
    private _touch = [0.9,0.02,true,[0,8.48,-1],0,false,false,true,-1,[0,0.49,0],0,0,[0,0,1],false];
    private _jump = [_landing select 0,_touch,_cfg] call amm_fnc_step;
    [_jump select 2,"hop"] call hemtt_fnc_assertEq;
    [abs (((_jump select 1) select 1) - 16.96) < 0.001] call hemtt_fnc_assert;
    _touch set [13,true];
    private _stop = [_landing select 0,_touch,_cfg] call amm_fnc_step;
    [_stop select 1,[]] call hemtt_fnc_assertEq;
    [_stop select 2,"impact"] call hemtt_fnc_assertEq;
    _touch set [13,false];
    _touch set [3,[0,2,0]];
    [([_landing select 0,_touch,_cfg] call amm_fnc_step) select 2,"impact"] call hemtt_fnc_assertEq;
    _frame set [12,[0,-0.6,0.8]];
    [([_air,_frame,_cfg] call amm_fnc_step) select 1,[]] call hemtt_fnc_assertEq;
    _frame set [12,[0,0,1]];
    _air set [9,[]];
    _air set [10,2];
    [([_air,_frame,_cfg] call amm_fnc_step) select 1,[]] call hemtt_fnc_assertEq;
}] call hemtt_fnc_test;

["M3 slide threshold steering limit and collision", {
    private _cfg = call amm_fnc_options;
    _cfg set [10,3.1];
    private _f = [0,0.01,true,[0,2,0],0,true,true,false,-1];
    private _entry = [[],_f,_cfg] call amm_fnc_step;
    [_entry select 1,[]] call hemtt_fnc_assertEq;
    _f set [3,[0,3,0]];
    _f set [6,false];
    private _slide = [_entry select 0,_f,_cfg] call amm_fnc_step;
    [_slide select 2,"slide"] call hemtt_fnc_assertEq;
    [abs (((_slide select 1) select 1) - 3.1) < 0.001] call hemtt_fnc_assert;
    _f set [4,1];
    private _turn = [_slide select 0,_f,_cfg] call amm_fnc_step;
    [((_turn select 1) select 0) > 0] call hemtt_fnc_assert;
    _f set [3,[0,0,0]];
    private _hit = [_turn select 0,_f,_cfg] call amm_fnc_step;
    [_hit select 2,"impact"] call hemtt_fnc_assertEq;
    [_hit select 1,[]] call hemtt_fnc_assertEq;
}] call hemtt_fnc_test;

["M2 approach and rebound at 30 60 120", {
    private _cfg = call amm_fnc_options;
    {
        private _dt = 1 / _x;
        private _v = [0,15,-4];
        private _pos = [0,0,0.42];
        private _state = ["flight",0,-1,true,-1,-1,false,_v,_pos];
        private _now = 0.8;
        private _count = 0;
        private _jump = [];
        for "_i" from 1 to 20 do {
            _now = _now + _dt;
            _pos = _pos vectorAdd (_v vectorMultiply _dt);
            private _ground = (_pos select 2) <= 0;
            if (_ground) then { _pos set [2,0] };
            private _frame = [_now,_dt,_ground,_v,0,false,false,true,-1,_pos,0,_pos select 2,[0,0,1],false];
            private _result = [_state,_frame,_cfg] call amm_fnc_step;
            _state = _result select 0;
            if ((_result select 1) isNotEqualTo []) then { _v = _result select 1 };
            if (_result select 2 == "approach") then { _count = _count + 1 };
            if (_ground) exitWith { _jump = _result };
        };
        [_count,1] call hemtt_fnc_assertEq;
        [_jump select 2,"hop"] call hemtt_fnc_assertEq;
        [abs (((_jump select 1) select 1) - 15.9) < 0.001,str _jump] call hemtt_fnc_assert;
    } forEach [30,60,120];
}] call hemtt_fnc_test;
