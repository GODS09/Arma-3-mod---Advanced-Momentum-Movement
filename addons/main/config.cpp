class CfgPatches {
    class amm_main {
        name = "Advanced Momentum Movement";
        author = "GODS09";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.22;
        requiredAddons[] = {"A3_Data_F", "cba_main", "cba_xeh", "cba_common", "cba_settings", "cba_keybinding"};
    };
};

class CfgFunctions {
    class amm {
        tag = "amm";
        class main {
            file = "\x\amm\addons\main\functions";
            class preInit {};
            class postInit {postInit = 1;};
            class input {};
            class uiBlocked {};
            class sample {};
            class surface {};
            class damp {};
            class impact {};
            class landing {};
            class damageHooks {};
            class damageEvent {};
            class contactLog {};
            class options {};
            class step {};
            class slope {};
            class slide {};
            class sound {};
            class motion {};
            class terrain {};
            class steer {};
            class impulse {};
            class blocked {};
            class apply {};
            class trace {};
            class diagnostics {};
            class tick {};
            class reset {};
            class stamina {};
            class pose {};
            class hud {};
            class shutdown {};
        };
    };
};

class Extended_PreInit_EventHandlers {
    class amm_main {
        init = "call amm_fnc_preInit";
    };
};

class RscTitles {
    class amm_speed {
        idd = -1;
        duration = 1e10;
        fadeIn = 0;
        fadeOut = 0;
        movingEnable = 0;
        onLoad = "uiNamespace setVariable ['amm_display',_this select 0]";
        onUnload = "uiNamespace setVariable ['amm_display',displayNull]";
        class controls {
            class value {
                type = 0;
                idc = 7101;
                style = 2;
                text = "";
                font = "RobotoCondensedBold";
                sizeEx = "0.036 * safeZoneH";
                x = "safeZoneX + safeZoneW * 0.835";
                y = "safeZoneY + safeZoneH * 0.74";
                w = "safeZoneW * 0.145";
                h = "safeZoneH * 0.05";
                colorText[] = {1,1,1,1};
                colorBackground[] = {0.02,0.04,0.06,0.65};
                shadow = 1;
            };
            class details: value {
                idc = 7102;
                style = 528;
                sizeEx = "0.020 * safeZoneH";
                x = "safeZoneX + safeZoneW * 0.68";
                y = "safeZoneY + safeZoneH * 0.18";
                w = "safeZoneW * 0.30";
                h = "safeZoneH * 0.45";
                lineSpacing = 1;
            };
        };
    };
};
