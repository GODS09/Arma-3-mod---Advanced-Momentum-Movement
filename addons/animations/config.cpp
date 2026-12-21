class CfgPatches {
    class amm_animations {
        name = "AMM Animations";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.22;
        requiredAddons[] = {"amm_main","A3_Anims_F"};
    };
};

class CfgFunctions {
    class amm {
        class animations {
            file = "\x\amm\addons\animations\functions";
            class slidePose {};
        };
    };
};
