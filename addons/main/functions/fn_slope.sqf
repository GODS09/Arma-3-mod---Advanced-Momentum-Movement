// Из g удаляем составляющую вдоль нормали. AZ — по часовой стрелке от +Y.
params ["_normal","_enabled","_scale","_maxAngle"];
private _n = vectorNormalized _normal;
private _angle = acos (((_n select 2) max -1) min 1);
private _safe = (_angle <= _maxAngle + 0.001) && {(_n select 2) > 0.3};
private _gravity = [0,0,0];
private _azimuth = -1;
if (_angle > 0.01 && _safe) then {
    _azimuth = (((_n select 0) atan2 (_n select 1)) + 360) % 360;
    if (_enabled) then {
        private _g = [0,0,-9.81 * _scale];
        _gravity = _g vectorDiff (_n vectorMultiply (_n vectorDotProduct _g));
    };
};
[_angle,_azimuth,_gravity,_safe]
