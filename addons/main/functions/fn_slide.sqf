// Свой касательный импульс. Шаг не длиннее 1/120 с. Расчёт без чтения мира.
params ["_carry","_normal","_gravity","_dt","_axis","_brake","_drag","_resistance","_turn","_limit"];
private _n = vectorNormalized _normal;
private _v = _carry vectorDiff (_n vectorMultiply (_carry vectorDotProduct _n));
private _steps = 1 max ceil (_dt * 120 - 0.0001);
private _h = _dt / _steps;
private _angle = _axis * _turn * _h;
private _cos = cos _angle;
private _sin = sin _angle;
for "_i" from 1 to _steps do {
    private _old = vectorMagnitude _v;
    if (_angle != 0) then {
        _v = (_v vectorMultiply _cos) vectorAdd ((_v vectorCrossProduct _n) vectorMultiply _sin);
    };
    _v = _v vectorAdd (_gravity vectorMultiply _h);
    private _s = vectorMagnitude _v;
    if (_s > 0.00001) then {
        // Точное затухание ds/dt = -k*s - q*s². Торможение не меняет знак.
        private _decay = exp (-_drag * _h);
        private _span = _h;
        if (_drag > 0.0001) then { _span = (1 - _decay) / _drag };
        private _next = ((_s * _decay) / (1 + _resistance * _s * _span) - _brake * _span) max 0;
        if (_limit >= 0) then { _next = _next min (_limit max _old) };
        _v = _v vectorMultiply (_next / _s);
    };
};
_v
