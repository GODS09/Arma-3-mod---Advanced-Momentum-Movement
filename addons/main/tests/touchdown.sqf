["VR slide via CBA with and without rifle", {
    if (isMultiplayer || {worldName != "VR"} || {!hasInterface}) exitWith {["local VR only"] call hemtt_fnc_fail};
    amm_debug = true;
    amm_extended = true;
    amm_slideMaxTime = 1.5;
    {
        _x params ["_class","_id"];
        private _unit = (createGroup west) createUnit [_class,[3100 + 8 * _forEachIndex,3100,0],[],0,"NONE"];
        if (_forEachIndex == 0) then {removeAllWeapons _unit};
        if (_forEachIndex == 2) then {
            removeAllWeapons _unit;
            _unit addWeapon "hgun_P07_F";
            _unit selectWeapon "hgun_P07_F";
        };
        selectPlayer _unit;
        sleep 3;
        diag_log format ["[AMM] stance before slide anim=%1 stance=%2 weapon=%3",animationState _unit,stance _unit,currentWeapon _unit];
        private _bind = ["Advanced Momentum Movement",_id] call CBA_fnc_getKeybind;
        private _pos = getPosASL _unit;
        private _t = time;
        [call (_bind select 3),"CBA slide down"] call hemtt_fnc_assert;
        private _frame = [_unit,time,0.01] call amm_fnc_sample;
        [_frame select [5,2],[true,true]] call hemtt_fnc_assertEq;
        [!amm_slideEdge && amm_slideHeld] call hemtt_fnc_assert;
        // Только разбег задаётся тестом. Поза, скорость и последующие кадры — реальный путь AMM.
        _frame set [3,[0,7,0]];
        private _out = [[],_frame,call amm_fnc_options] call amm_fnc_step;
        amm_state = _out select 0;
        [_out select 2,"slide"] call hemtt_fnc_assertEq;
        [_unit,true] call amm_fnc_pose;
        [[_unit,_out select 1] call amm_fnc_apply] call hemtt_fnc_assert;
        private _lowAt = -1;
        waitUntil {
            if (toLowerANSI animationState _unit find "amovpsit" == 0 && (_lowAt < 0)) then { _lowAt = time - _t };
            time - _t >= 0.9
        };
        private _pose = stance _unit;
        private _model = ["pelvis","spine3","leftfoot","rightfoot"] apply {_unit selectionPosition _x};
        private _hit = ["pelvis","spine3","leftfoot","rightfoot"] apply {_unit selectionPosition [_x,"HitPoints"]};
        diag_log format ["[AMM] BODY %1 %2 %3 %4",currentWeapon _unit,animationState _unit,_model,_hit];
        _model params ["_hips","_back","_left","_right"];
        [(_hips select 2) - ((_left select 2) min (_right select 2)) < 0.38 && {(_back select 1) < (_hips select 1)} && {(_left select 1) > (_hips select 1) + 0.2} && {(_right select 1) > (_hips select 1) + 0.2},str _model] call hemtt_fnc_assert;
        diag_log format ["[AMM] stance transition lowAt=%1 pose=%2 anim=%3",_lowAt,_pose,animationState _unit];
        private _panel = (uiNamespace getVariable ["amm_display",displayNull]) displayCtrl 7102;
        [ctrlShown _panel && {(ctrlText _panel) find "slide" >= 0},"HUD slide"] call hemtt_fnc_assert;
        waitUntil {
            if (toLowerANSI animationState _unit find "amovpsit" == 0 && (_lowAt < 0)) then { _lowAt = time - _t };
            amm_state param [0,""] != "slide" || {time - _t > 1.8}
        };
        _pose = stance _unit;
        private _elapsed = time - _t;
        private _distance = _pos distance2D _unit;
        call (_bind select 4);
        diag_log format ["[AMM] VR slide id=%1 weapon=%2 dt=%3 dxy=%4 pose=%5 released=%6 damage=%7 lowAt=%8",_id,currentWeapon _unit,_elapsed,_distance,_pose,!amm_slideHeld,damage _unit,_lowAt];
        [!amm_slideHeld && (_elapsed >= 1.49) && (_elapsed < 1.65) && (_distance > 8) && (_lowAt >= 0) && (_lowAt < _elapsed) && (damage _unit == 0),_id] call hemtt_fnc_assert;
        sleep 0.5;
    } forEach [["B_Soldier_F","amm_slideC"],["B_Soldier_F","amm_slideShiftC"],["B_Soldier_F","amm_slideC"]];
    amm_debug = false;
    amm_extended = false;
    amm_slideMaxTime = 0;
    sleep 0.15;
    [isNull amm_damageOwner,"dangling damage hooks"] call hemtt_fnc_assert;
}] call hemtt_fnc_test;

["VR wall and hold after stopping", {
    if (isMultiplayer || {worldName != "VR"} || {!hasInterface}) exitWith {["local VR only"] call hemtt_fnc_fail};
    private _unit = (createGroup west) createUnit ["B_Soldier_VR_F",[3450,3450,0],[],0,"NONE"];
    selectPlayer _unit;
    private _wall = "Land_CncWall4_F" createVehicleLocal [3450,3454,0];
    amm_debug = true;
    sleep 1;
    private _origin = getPosASL _unit;
    private _key = ["Advanced Momentum Movement","amm_slideC"] call CBA_fnc_getKeybind;
    call (_key select 3);
    private _frame = [_unit,time,0.01] call amm_fnc_sample;
    _frame set [3,[0,7,0]];
    private _out = [[],_frame,call amm_fnc_options] call amm_fnc_step;
    amm_state = _out select 0;
    [_unit,true] call amm_fnc_pose;
    [[_unit,_out select 1] call amm_fnc_apply] call hemtt_fnc_assert;
    sleep 1;
    private _distance = _origin distance2D _unit;
    diag_log format ["[AMM] WALL dxy=%1 speed=%2 phase=%3 wallDistance=%4",_distance,velocity _unit,amm_state param [0,""],_origin distance2D _wall];
    [(_distance > 1) && (_distance < 4) && {((velocity _unit) distance2D [0,0]) < 0.5} && {amm_state param [0,""] != "slide"},"blocked slide"] call hemtt_fnc_assert;
    call (_key select 4);
    amm_debug = false;
}] call hemtt_fnc_test;

["VR Bunny Hop without slide or forward input", {
    if (isMultiplayer || {worldName != "VR"} || {!hasInterface}) exitWith {["local VR only"] call hemtt_fnc_fail};
    private _unit = (createGroup west) createUnit ["B_Soldier_F",[3500,3500,0],[],0,"NONE"];
    selectPlayer _unit;
    sleep 1;
    amm_debug = true;
    waitUntil {amm_unit isEqualTo _unit && {isTouchingGround _unit} && {!(call amm_fnc_uiBlocked)}};
    sleep 0.4;
    amm_sound = true;
    amm_volume = 8;
    private _jump = ["Advanced Momentum Movement","amm_jump"] call CBA_fnc_getKeybind;
    [call (_jump select 3) && amm_jumpHeld,"jump callback"] call hemtt_fnc_assert;
    private _frame = [_unit,time,0.01] call amm_fnc_sample;
    _frame set [3,[0,9.5,0]];
    private _cfg = call amm_fnc_options;
    _cfg set [7,0];
    private _out = [[],_frame,_cfg] call amm_fnc_step;
    amm_state = _out select 0;
    [[_unit,_out select 1] call amm_fnc_apply] call hemtt_fnc_assert;
    private _start = time;
    private _speeds = [];
    private _last = true;
    waitUntil {
        private _ground = isTouchingGround _unit;
        if (_last && !_ground) then { _speeds pushBack ((velocity _unit) distance2D [0,0]) };
        _last = _ground;
        count _speeds == 10 || {time - _start > 10.5}
    };
    call (_jump select 4);
    sleep 1.4;
    diag_log format ["[AMM] HOPS measured=%1 dxy=%2 damage=%3",_speeds,[3500,3500] distance2D _unit,damage _unit];
    diag_log format ["[AMM] HORNS count=%1",amm_soundCount];
    amm_sound = false;
    amm_debug = false;
    amm_volume = 100;
    [amm_soundCount,[0,10] select isClass (configFile >> "CfgPatches" >> "amm_audio")] call hemtt_fnc_assertEq;
    [count _speeds,10] call hemtt_fnc_assertEq;
    [(_speeds select 9) > 11.2 && {damage _unit == 0} && {isTouchingGround _unit},str _speeds] call hemtt_fnc_assert;
}] call hemtt_fnc_test;

["VR landing matrix and raw reference", {
    if (isMultiplayer || {worldName != "VR"} || {!hasInterface}) exitWith {["local VR only"] call hemtt_fnc_fail};
    private _group = createGroup west;
    {
        _x params ["_kmh","_up",["_raw",false]];
        private _unit = _group createUnit ["B_Soldier_F", [3200 + 8 * _forEachIndex,3200,0], [], 0, "NONE"];
        selectPlayer _unit;
        amm_debug = true;
        amm_probe = _raw;
        sleep 0.45;
        private _start = time;
        private _base = getPosASL _unit;
        private _before = damage _unit;
        private _frame = [_unit,time,0.01] call amm_fnc_sample;
        _frame set [3,[0,_kmh / 3.6,0]];
        _frame set [8,_start];
        private _options = call amm_fnc_options;
        _options set [7,0];
        _options set [3,_up];
        amm_vertical = _up;
        private _initial = [[],_frame,_options] call amm_fnc_step;
        amm_state = _initial select 0;
        [[_unit,_initial select 1] call amm_fnc_apply,"initial velocity"] call hemtt_fnc_assert;
        private _approach = false;
        private _air = false;
        private _touch = [];
        private _prev = [];
        waitUntil {
            private _v = velocity _unit;
            private _ground = isTouchingGround _unit;
            if ((amm_state param [0,""]) == "landing") then { _approach = true };
            if (_air && _ground && {_touch isEqualTo []}) then {
                _touch = [_prev,diag_frameNo,_v,damage _unit];
            };
            if (!_ground) then {
                _air = true;
                _prev = [diag_frameNo,_v,(getPosATL _unit) select 2];
            };
            time - _start > (2 * _up / 9.81 + 0.32) || {!alive _unit}
        };
        private _delta = damage _unit - _before;
        diag_log format ["[AMM] MATRIX %1 up=%2 raw=%3 delta=%4 allowed=%5 touch=%6 end=%7 dxy=%8 landing=%9",_kmh,_up,_raw,_delta,isDamageAllowed _unit,_touch,velocity _unit,_base distance2D _unit,_approach];
        [_air && {_touch isNotEqualTo []} && {isDamageAllowed _unit},str _x] call hemtt_fnc_assert;
        if (!_raw) then {
            [_delta == 0 && (_kmh < 40 || _approach),str _x] call hemtt_fnc_assert;
        } else {
            [!_approach && (_delta > 0) && (amm_hitTime >= _start),"control, no change to engine damage"] call hemtt_fnc_assert;
        };
    } forEach [[20,4.5],[30,4.5],[35,4.5],[40,4.5],[45,4.5],[50,4.5],[60,4.5],[80,4.5],[100,4.5],[150,4.5],[45,2],[45,6],[45,4.5,true]];
    amm_vertical = 4.5;
    amm_probe = false;
    amm_debug = false;
    sleep 0.4;
}] call hemtt_fnc_test;

["VR downhill ramp", {
    if (isMultiplayer || {worldName != "VR"} || {!hasInterface}) exitWith {["VR only"] call hemtt_fnc_fail};
    {
        private _center = [4100 + 100 * _forEachIndex,4100,4];
        private _ramp = createVehicleLocal ["Land_VR_Block_02_F",_center,[],0,"CAN_COLLIDE"];
        _ramp setVectorDirAndUp [[0,cos _x,-sin _x],[0,sin _x,cos _x]];
        sleep 0.15;
        private _hit = lineIntersectsSurfaces [_center vectorAdd [0,0,15],_center vectorDiff [0,0,10],objNull,objNull,true,1,"GEOM","NONE"];
        [_hit isNotEqualTo [],"missing platform"] call hemtt_fnc_assert;
        if (_hit isNotEqualTo []) then {
            private _point = (_hit select 0) select 0;
            private _unit = (createGroup west) createUnit ["B_Soldier_F",ASLToATL (_point vectorAdd [0,0,0.08]),[],0,"CAN_COLLIDE"];
            selectPlayer _unit;
            private _n = (_hit select 0) select 1;
            if (_x > 0) then { _unit setDir ((_n select 0) atan2 (_n select 1)) };
            sleep 0.7;
            private _origin = getPosASL _unit;
            private _surface = [_unit,_origin] call amm_fnc_surface;
            diag_log format ["[AMM] RAMP input=%1 size=%2 surface=%3 hit=%4 z=%5 ground=%6",_x,boundingBoxReal _ramp,_surface,_point,_origin,isTouchingGround _unit];
            if (_x > 0) then {
                private _down = vectorNormalized [_n select 0,_n select 1,0];
                [((vectorDir _unit) vectorDotProduct _down) > 0.99,"rest orientation"] call hemtt_fnc_assert;
            };
            amm_debug = true;
            ["slide",true] call amm_fnc_input;
            sleep 0.55;
            diag_log format ["[AMM] RAMP state=%1 motion=%2 dxy=%3 v=%4 damage=%5",amm_state param [0,""],amm_motion,_origin distance2D _unit,velocity _unit,damage _unit];
            private _ok = (amm_state param [0,""]) == "slide" && {((velocity _unit) vectorDotProduct [0,cos _x,-sin _x]) > 0.35};
            [_ok,_x >= 10,str _x] call hemtt_fnc_assertEq;
            if (_x >= 10) then {
                [_origin distance2D _unit > 0.1 && {((getPosASL _unit) select 2) < (_origin select 2)},"no descent"] call hemtt_fnc_assert;
                if (_x > amm_poseSlope) then { [isNull amm_poseOwner,"steep pose"] call hemtt_fnc_assert };
            };
            [abs (acos ((_surface select 1) select 2) - _x) < 0.02 && {damage _unit == 0},str _surface] call hemtt_fnc_assert;
            ["slide",false] call amm_fnc_input;
            amm_debug = false;
            sleep 0.3;
        };
    } forEach [0,5,10,15,20,30,45,60];
}] call hemtt_fnc_test;

["VR slide jump to held landing", {
    if (isMultiplayer || {worldName != "VR"} || {!hasInterface}) exitWith {["local VR only"] call hemtt_fnc_fail};
    private _unit = (createGroup west) createUnit ["B_Soldier_F",[3800,3800,0],[],0,"NONE"];
    selectPlayer _unit;
    amm_debug = true;
    amm_slideMaxTime = 0;
    amm_slideToggle = true;
    amm_sound = true;
    amm_volume = 8;
    sleep 1;
    ["slide",true] call amm_fnc_input;
    ["slide",true] call amm_fnc_input;
    ["slide",false] call amm_fnc_input;
    [amm_slideHeld && amm_slideEdge] call hemtt_fnc_assert;
    private _frame = [_unit,time,0.01] call amm_fnc_sample;
    _frame set [3,[0,7,0]];
    private _out = [[],_frame,call amm_fnc_options] call amm_fnc_step;
    amm_state = _out select 0;
    [_unit,true] call amm_fnc_pose;
    [[_unit,_out select 1] call amm_fnc_apply] call hemtt_fnc_assert;
    sleep 1.8;
    [amm_state param [0,""],"slide"] call hemtt_fnc_assertEq;
    private _t = time;
    ["jump",true] call amm_fnc_input;
    sleep 0.12;
    ["jump",false] call amm_fnc_input;
    [!isTouchingGround _unit && {amm_state param [0,""] == "flight"}] call hemtt_fnc_assert;
    waitUntil {amm_lastLanding >= _t || {time - _t > 1.6}};
    sleep 0.35;
    diag_log format ["[AMM] COMBO state=%1 v=%2 anim=%3 land=%4 damage=%5 horns=%6",amm_state param [0,""],velocity _unit,animationState _unit,amm_lastLanding,damage _unit,amm_soundCount];
    [amm_state param [0,""],"slide"] call hemtt_fnc_assertEq;
    [amm_soundCount == 0 && {damage _unit == 0}] call hemtt_fnc_assert;
    ["slide",true] call amm_fnc_input;
    ["slide",false] call amm_fnc_input;
    sleep 0.4;
    [!amm_slideHeld && {amm_state param [0,""] != "slide"}] call hemtt_fnc_assert;
    amm_slideToggle = false;
    amm_sound = false;
    amm_volume = 100;
    amm_debug = false;
}] call hemtt_fnc_test;

["VR slope directions and downhill jump", {
    if (isMultiplayer || {worldName != "VR"} || {!hasInterface}) exitWith {["VR only"] call hemtt_fnc_fail};
    {
        _x params ["_heading","_offset","_speed","_jump"];
        private _center = [4100 + 100 * _forEachIndex,4300,4];
        private _ramp = createVehicleLocal ["Land_VR_Block_02_F",_center,[],0,"CAN_COLLIDE"];
        private _axis = [sin _heading,cos _heading,0];
        _ramp setVectorDirAndUp [
            (_axis vectorMultiply cos 20) vectorAdd [0,0,-sin 20],
            (_axis vectorMultiply sin 20) vectorAdd [0,0,cos 20]
        ];
        sleep 0.15;
        // Берём нормаль из GEOM. Независимо проверяем высоту на метр впереди.
        private _surfaceAt = {
            params ["_where"];
            private _hit = lineIntersectsSurfaces [_where vectorAdd [0,0,15],_where vectorDiff [0,0,15],objNull,objNull,true,1,"GEOM","NONE"];
            [_hit isNotEqualTo [] && {((_hit select 0) select 2) isEqualTo _ramp},"past edge of ramp"] call hemtt_fnc_assert;
            _hit select 0
        };
        private _anchor = _center vectorDiff (_axis vectorMultiply ([0,4] select _jump));
        ([_anchor] call _surfaceAt) params ["_point","_n"];
        private _down = vectorNormalized [_n select 0,_n select 1,0];
        private _az = (_down select 0) atan2 (_down select 1);
        private _dir = [sin (_az + _offset),cos (_az + _offset),0];
        private _next = ([_anchor vectorAdd _dir] call _surfaceAt) select 0;
        private _drop = (_point select 2) - (_next select 2);
        [abs (_drop - (tan 20) * (cos _offset)) < 0.005 && {(_axis vectorDotProduct _down) > 0.999},str [_drop,_n]] call hemtt_fnc_assert;
        private _unit = (createGroup west) createUnit ["B_Soldier_F",ASLToATL (_point vectorAdd [0,0,0.08]),[],0,"CAN_COLLIDE"];
        selectPlayer _unit;
        _unit setDir (_az + _offset);
        sleep 0.85;
        [((vectorDir _unit) vectorDotProduct _dir) > 0.99,"facing before slide"] call hemtt_fnc_assert;
        amm_debug = true;
        ["slide",true] call amm_fnc_input;
        private _frame = [_unit,time,0.01] call amm_fnc_sample;
        _frame set [3,_dir vectorMultiply _speed];
        private _out = [[],_frame,call amm_fnc_options] call amm_fnc_step;
        amm_state = _out select 0;
        [_unit,true] call amm_fnc_pose;
        [[_unit,_out select 1] call amm_fnc_apply] call hemtt_fnc_assert;
        private _start = time;
        {
            waitUntil {time - _start > _x};
            private _floor = [_unit,getPosASL _unit] call amm_fnc_surface;
            [(_floor select 0) < 0.012 && {((_floor select 1) vectorDotProduct _n) > 0.999},"lost ramp"] call hemtt_fnc_assert;
            [amm_state param [0,""],"slide",str velocity _unit] call hemtt_fnc_assertEq;
            [abs ((amm_state select 1) - _start) < 0.02,"slide restarted"] call hemtt_fnc_assert;
        } forEach [0.05,0.15,0.3,0.45];
        private _v = velocity _unit;
        private _along = _v vectorDotProduct _down;
        private _delta = (getPosASL _unit) vectorDiff _point;
        diag_log format ["[AMM] DIRECT slopeAZ=%1 offset=%2 facing=%3 drop=%4 delta=%5 v=%6 along=%7",_az,_offset,getDir _unit,_drop,_delta,_v,_along];
        [_along > _speed * cos _offset + 0.35 && {damage _unit == 0} && {(_delta vectorDotProduct _dir) > 1},str _v] call hemtt_fnc_assert;
        if (_offset == 180) then { [_along < -0.5,"must still move uphill"] call hemtt_fnc_assert };
        if (_jump) then {
            ["jump",true] call amm_fnc_input;
            sleep 0.10;
            ["jump",false] call amm_fnc_input;
            diag_log format ["[AMM] RAMP jump=%1",velocity _unit];
            [!isTouchingGround _unit && {((velocity _unit) vectorDotProduct _down) > _along}] call hemtt_fnc_assert;
        };
        ["slide",false] call amm_fnc_input;
        if (_jump) then {
            waitUntil {isTouchingGround _unit || {time - _start > 2.5}};
            private _land = [_unit,getPosASL _unit] call amm_fnc_surface;
            diag_log format ["[AMM] RAMP jumpLand=%1 delta=%2 damage=%3",_land,(getPosASL _unit) vectorDiff _point,damage _unit];
            [isTouchingGround _unit && {((_land select 1) vectorDotProduct _n) > 0.999},"land off ramp"] call hemtt_fnc_assert;
        };
        amm_debug = false;
        sleep 0.4;
    } forEach [[90,0,4,false],[90,180,4,false],[90,90,4,false],[0,0,3,true]];
}] call hemtt_fnc_test;

["VR local sound guards and optional components", {
    if (isMultiplayer || {worldName != "VR"} || {!hasInterface}) exitWith {["VR only"] call hemtt_fnc_fail};
    private _unit = (createGroup west) createUnit ["B_Soldier_F",[3980,3900,0],[],0,"NONE"];
    selectPlayer _unit;
    sleep 1;
    private _audio = isClass (configFile >> "CfgPatches" >> "amm_audio");
    private _anim = isClass (configFile >> "CfgPatches" >> "amm_animations");
    diag_log format ["[AMM] COMPONENTS anim=%1 audio=%2",_anim,_audio];
    [!isNil "amm_fnc_slidePose",_anim] call hemtt_fnc_assertEq;
    amm_volume = 5;
    amm_sound = true;
    amm_spatial = false;
    amm_interval = 0.15;
    private _stamp = time;
    private _id = [_unit,_stamp] call amm_fnc_sound;
    [_id >= 0,_audio] call hemtt_fnc_assertEq;
    if (_audio) then {stopSound _id};
    amm_vanilla = true;
    amm_spatial = true;
    [[_unit,_stamp] call amm_fnc_sound,-1] call hemtt_fnc_assertEq;
    _id = [_unit,_stamp + 0.3] call amm_fnc_sound;
    [_id >= 0] call hemtt_fnc_assert;
    stopSound _id;
    [[_unit,_stamp + 0.31] call amm_fnc_sound,-1] call hemtt_fnc_assertEq;
    amm_soundSelf = false;
    [[_unit,_stamp + 0.6] call amm_fnc_sound,-1] call hemtt_fnc_assertEq;
    amm_soundSelf = true;
    amm_sound = false;
    [[_unit,_stamp + 0.9] call amm_fnc_sound,-1] call hemtt_fnc_assertEq;
    amm_vanilla = false;
    amm_volume = 100;
    [amm_soundCount,[1,2] select _audio] call hemtt_fnc_assertEq;
}] call hemtt_fnc_test;
