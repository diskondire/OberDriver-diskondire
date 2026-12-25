local T=require("vise_test")
T.test("staged passenger modules and blip route resolve on VISE 0.9.8",function()
    T.truthy(vise.native.resolve("VISE::_START_GPS_ROUTE_TO_BLIP"))
    for _,name in {"VEHICLE::GET_DISPLAY_NAME_FROM_VEHICLE_MODEL","VISE::_GET_TEXT_LABEL",
        "AUDIO::_IS_ANY_SCRIPTED_CONVERSATION_ONGOING","HUD::_UI_PROMPT_GET_ACTIVE_PROMPT_TEXT",
        "HUD::_UI_IS_MISSION_HUD_TRACKER_PROMPT_VISIBLE","MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED"} do
        T.truthy(vise.native.resolve(name))
    end
    T.equal(type(require("rydeme/passengers/manager").make_fare),"function")
    T.equal(type(require("rydeme/rides/party").finish),"function")
    T.equal(type(require("rydeme/passengers/inside").drop),"function")
    T.equal(type(require("rydeme/dispatch/group").capacity),"function")
    T.equal(require("rydeme/core/config").version,"0.5.5-dev.11")
    T.equal(require("rydeme/economy/pay").distanceBonus(10000,1,1),0)
    T.assert_not_called("VISE::_ADD_CASH")
end)
