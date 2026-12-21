// Штатная передача звука возможна только по явному выбору. В обычном
// режиме девятый параметр playSound3D равен true (локальное воспроизведение).
params ["_unit","_stamp"];
if (amm_lastAudioLanding >= _stamp || {([_unit] call amm_fnc_blocked) != ""}) exitWith {-1};
amm_lastAudioLanding = _stamp;
if (!amm_sound || (amm_volume <= 0) || {amm_lastSound >= 0 && {_stamp - amm_lastSound < amm_interval}}) exitWith {-1};
private _network = isMultiplayer && amm_spatial && amm_soundOthers && amm_broadcast;
if (!amm_soundSelf && !_network) exitWith {-1};
private _file = "A3\Sounds_F\sfx\blip1.wss";
if (!amm_vanilla) then {
    private _resource = getArray (configFile >> "CfgSounds" >> "amm_bhopHorn" >> "sound");
    _file = _resource param [0,""];
    if (_file select [0,1] == "\") then { _file = _file select [1] };
};
if (_file == "") exitWith {-1};
private _id = -1;
if (amm_spatial) then {
    _id = playSound3D [_file,_unit,false,(getPosASL _unit) vectorAdd [0,0,0.45],amm_volume / 100,amm_pitch,amm_distance,0,!_network,false];
} else {
    _id = playSoundUI [_file,amm_volume / 100,amm_pitch,true];
};
if (_id < 0) exitWith {-1};
if (!amm_soundSelf) then {stopSound _id};
amm_lastSound = _stamp;
amm_soundCount = amm_soundCount + 1;
if (amm_debug) then {
    diag_log format ["[AMM] horn t=%1 count=%2 spatial=%3 network=%4 vanilla=%5 id=%6",_stamp,amm_soundCount,amm_spatial,_network,amm_vanilla,_id];
};
_id
