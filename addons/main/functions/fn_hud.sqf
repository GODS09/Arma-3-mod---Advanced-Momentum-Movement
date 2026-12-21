disableSerialization;
params ["_show", ["_speed", 0]];
private _display = uiNamespace getVariable ["amm_display", displayNull];
if (!_show) exitWith {
    if (!isNull _display) then { amm_layer cutText ["", "PLAIN"] };
    amm_nextHud = 0;
};
if (diag_tickTime < amm_nextHud) exitWith {};
amm_nextHud = diag_tickTime + 0.1;
if (isNull _display) then {
    amm_layer cutRsc ["amm_speed", "PLAIN", 0, false];
    _display = uiNamespace getVariable ["amm_display", displayNull];
};
if (isNull _display) exitWith {};
private _value = [_speed, _speed * 3.6] select amm_kmh;
private _unit = ["м/с", "км/ч"] select amm_kmh;
private _simple = _display displayCtrl 7101;
private _panel = _display displayCtrl 7102;
_simple ctrlShow (amm_showSpeed && !amm_extended);
_panel ctrlShow amm_extended;
_simple ctrlSetText format ["%1 %2", _value toFixed 1, _unit];
if (amm_extended) then {
    private _phase = amm_state param [0,"ground"];
    private _yn = ["нет","да"];
    private _carry = amm_state param [9,[]];
    private _momentum = "—";
    if (_carry isNotEqualTo []) then { _momentum = format ["%1 / %2",(_carry select 0) toFixed 2,(_carry select 1) toFixed 2] };
    amm_surfaceInfo params ["_angle","_az","_g"];
    private _lines = [
        format ["Скорость     %1 км/ч",(_speed * 3.6) toFixed 1],
        format ["По горизонтали     %1 м/с",_speed toFixed 2],
        format ["По вертикали     %1 м/с",((velocity player) select 2) toFixed 2],
        "Состояние     " + _phase,
        "Клавиша подката     " + (_yn select amm_slideHeld),
        "Подкат активен     " + (_yn select (_phase == "slide")),
        format ["Подкат     %1 / %2 с",amm_slideElapsed toFixed 2,([amm_slideMaxTime toFixed 2,"∞"] select (amm_slideMaxTime == 0))],
        "На земле     " + (_yn select isTouchingGround player),
        "Анимация     " + animationState player,
        format ["Урон     %1 %%",((damage player) * 100) toFixed 2],
        "Источник     " + amm_lastSource,
        "Фаза подката     " + amm_motion,
        "Инерция XY, м/с     " + _momentum,
        format ["Уклон %1°   Азимут %2",_angle toFixed 1,[_az toFixed 0,"—"] select (_az < 0)],
        format ["Вдоль склона     %1 м/с²",(vectorMagnitude _g) toFixed 2],
        format ["Трение %1 1/с    %2",amm_effectiveDrag toFixed 3,amm_material],
        format ["Звуков %1   Посадка %2",amm_soundCount,[amm_lastLanding toFixed 2,"—"] select (amm_lastLanding < 0)],
        format ["FPS     %1",round diag_fps]
    ];
    _panel ctrlSetText (_lines joinString endl);
};
