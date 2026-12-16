-- ===========================================================================
--	Options
-- ===========================================================================
if UI.IsInFrontEnd() then
include("CAIUIScreenManager") -- self-runs UIScreenManager:Init() and publishes CAI.UIManager
end

include("Civ6Common");
include("InstanceManager");
include("PopupDialog");
include("PlayerSetupLogic");

-- Platform compatibility: IsMacBuild() from caiUtils, included at the end of this file,
-- tells the Aspyr macOS build apart (UI.GetAspyrAppVersion cannot: the Windows build
-- exposes it too). Aspyr's Options.lua drops the borderless window mode, and
-- their Options.xml omits the tuner, multi-GPU, leader motion blur, touch input, RGB
-- lighting and mouse capture controls (so those Controls.* entries are nil on Mac).
-- The affected blocks below are guarded so this one file serves both platforms.
-- The guarded vanilla blocks keep their original indentation on purpose, so
-- this full copy still diffs cleanly against the vanilla file.


-- Quick utility function to determine if Rise and Fall is installed.
function HasExpansion1()
	local xp1ModId = "1B28771A-C749-434B-9053-D1380C553DE9";
	return Modding.IsModInstalled(xp1ModId);
end

-- Quick utility function to determine if Rise and Fall is installed.
function HasExpansion2()
	local xpModId = "4873eb62-8ccc-4574-b784-dda455e74e68";
	return Modding.IsModInstalled(xpModId);
end

function IsInGame()
	if(GameConfiguration ~= nil) then
		return GameConfiguration.GetGameState() ~= GameStateTypes.GAMESTATE_PREGAME;
	end
	return false;
end

-- ===========================================================================
--	DEBUG 
--	Toggle these for temporary debugging help.
-- ===========================================================================

local m_debugAlwaysAllowAllOptions	:boolean= false;	-- (false) When true no options are disabled, even when in game. :/


-- ===========================================================================
--	MEMBERS / VARIABLES
-- ===========================================================================


local _KeyBindingCategories = InstanceManager:new("KeyBindingCategory", "CategoryName", Controls.KeyBindingsStack);
local _KeyBindingActions = InstanceManager:new("KeyBindingAction", "Root", Controls.KeyBindingsStack);
local m_tabs;
local m_pendingGameConfigChanges;

local BORDERLESS_OPTION = 2;
local FULLSCREEN_OPTION = 1;
local WINDOWED_OPTION = 0;

local MIN_CHAT_TEXT_SIZE = 12;
local MAX_CHAT_TEXT_SIZE = 18;
local MIN_SCROLL_SPEED = 0;
local MAX_SCROLL_SPEED = 1.0;
local MIN_SCROLL_TEXT_SPEED = 0;
local MAX_SCROLL_TEXT_SPEED = 1.0;
local MIN_SCREEN_Y = 768;
local SCREEN_OFFSET_Y = 63;
local MIN_SCREEN_OFFSET_Y = -53;

_PromptRestartApp = false;
_PromptRestartGame = false;
_PromptResolutionAck = false;

-- Options for WebHook Frequency Pulldown
local webhookFreq_options = 
{
	{"LOC_WEBHOOK_FREQ_MY_TURN", TurnNotifyFrequencyModes.TurnNotify_MyTurn},
	{"LOC_WEBHOOK_FREQ_EVERY_TURN", TurnNotifyFrequencyModes.TurnNotify_EveryTurn}
};

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function OnOptionChangeRequiresAppRestart()
	_PromptRestartApp = true
end

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function OnOptionChangeRequiresGameRestart()
	_PromptRestartGame = true;
end

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function OnOptionChangeRequiresResolutionAck()
	_PromptResolutionAck = true;
end

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function OnPBCNotifyRemind_ShowOptions()
	-- Go to first tab where play-by-cloud options exist
	OnSelectTab(1);
	UIManager:QueuePopup( ContextPtr, PopupPriority.Current );
end

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function OnCancel()
	Options.RevertOptions();
	UserConfiguration.RestoreCheckpoint();

    RefreshKeyBinding();

	_PromptRestartApp = false;
	_PromptRestartGame = false;
    _PromptResolutionAck = false;

    local value = Options.GetAudioOption("Sound", "Master Volume");
	Controls.MasterVolSlider:SetValue(value / 100.0);
    Options.SetAudioOption("Sound", "Master Volume", value, 0);

    value = Options.GetAudioOption("Sound", "Music Volume"); 
    Controls.MusicVolSlider:SetValue(value / 100.0);
    Options.SetAudioOption("Sound", "Music Volume", value, 0);

    value = Options.GetAudioOption("Sound", "SFX Volume"); 
    Controls.SFXVolSlider:SetValue(value / 100.0);
    Options.SetAudioOption("Sound", "SFX Volume", value, 0);

    value = Options.GetAudioOption("Sound", "Ambience Volume"); 
    Controls.AmbVolSlider:SetValue(value / 100.0);
    Options.SetAudioOption("Sound", "Ambience Volume", value, 0);

    value = Options.GetAudioOption("Sound", "Speech Volume"); 
    Controls.SpeechVolSlider:SetValue(value / 100.0);
    Options.SetAudioOption("Sound", "Speech Volume", value, 0);

	value = Options.GetGraphicsOption("General", "MinimapSize") or 0.0;
	Controls.MinimapSizeSlider:SetValue(value);
	UI.SetMinimapSize(value);

	value = Options.GetUserOption("Interface", "ChatTextValue") or 12;
	Controls.ChatTextSizeSlider:SetValue(value);
	Options.SetUserOption("Interface", "ChatTextValue", value);

    value = Options.GetAudioOption("Sound", "Mute Focus"); 
    if (value == 0) then
        Controls.MuteFocusCheckbox:SetSelected(false);
    else
        Controls.MuteFocusCheckbox:SetSelected(true);
    end
    Options.SetAudioOption("Sound", "Mute Focus", value, 0);

	UIManager:DequeuePopup(ContextPtr);
end

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function OnReset()
    function EnableControls()
        Controls.ResetButton:SetDisabled(false);
        Controls.WindowCloseButton:SetDisabled(false);
        Controls.ConfirmButton:SetDisabled(true);
    end
	function ResetOptions()
		Options.ResetOptions();

		_PromptRestartApp = false;
		_PromptRestartGame = false;
        _PromptResolutionAck = false;

        PopulateGraphicsOptions();

		TemporaryHardCodedGoodness();
        EnableControls();
	end
    function CancelReset()
        EnableControls();
    end

    _kPopupDialog:AddText(Locale.Lookup("LOC_OPTIONS_RESET_OPTIONS_POPUP_TEXT"));
    _kPopupDialog:AddButton(Locale.Lookup("LOC_OPTIONS_RESET_OPTIONS_POPUP_YES"), function() ResetOptions(); end, nil, nil,"PopupButtonInstanceRed");  
		_kPopupDialog:AddButton(Locale.Lookup("LOC_OPTIONS_RESET_OPTIONS_POPUP_NO"), function() CancelReset(); end); 
    _kPopupDialog:Open();
    Controls.ResetButton:SetDisabled(true);
    Controls.ConfirmButton:SetDisabled(true);

    Controls.WindowCloseButton:SetDisabled(true);
end                       

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function OnConfirm()
    
    function KeepGraphicsChanges()
        -- Make sure the next game start uploads the changed settings telemetry
        Options.SetAppOption("Misc", "TelemetryUploadNecessary", 1);

        -- Save after applying the options to make sure they are valid
        Options.SaveOptions();
        PopulateGraphicsOptions();

        _PromptRestartApp = false;
	    _PromptRestartGame = false;
        _PromptResolutionAck = false;
        
        -- Do not call DequeuePopup, because PopupDialog calls self.Close() before calling this function
        --UIManager:DequeuePopup(ContextPtr);
    end

    function RevertGraphicsChanges()
        -- Revert the graphics option changes
        Options.RevertResolutionChanges();

        -- Save after reverting the options to make sure they are valid
        Options.SaveOptions();
        PopulateGraphicsOptions();

        _PromptRestartApp = false;
	    _PromptRestartGame = false;
        _PromptResolutionAck = false;
    end

	function ConfirmChanges()
		-- Confirm clicked: set audio system's .ini to slider values --
		Options.SetAudioOption("Sound", "Master Volume", Controls.MasterVolSlider:GetValue() * 100.0, 1);
		Options.SetAudioOption("Sound", "Music Volume", Controls.MusicVolSlider:GetValue() * 100.0, 1);
		Options.SetAudioOption("Sound", "SFX Volume", Controls.SFXVolSlider:GetValue() * 100.0, 1);
		Options.SetAudioOption("Sound", "Ambience Volume", Controls.AmbVolSlider:GetValue() * 100.0, 1);
		Options.SetAudioOption("Sound", "Speech Volume", Controls.SpeechVolSlider:GetValue() * 100.0, 1);
        if (Controls.MuteFocusCheckbox:IsSelected()) then
            Options.SetAudioOption("Sound", "Mute Focus", 1, 1);
        else
            Options.SetAudioOption("Sound", "Mute Focus", 0, 1);
        end

        -- Now we apply the userconfig options
		UserConfiguration.SetValue("QuickCombat",					Options.GetUserOption("Gameplay", "QuickCombat"));
		UserConfiguration.SetValue("QuickMovement",					Options.GetUserOption("Gameplay", "QuickMovement"));
		UserConfiguration.SetValue("AutoEndTurn",					Options.GetUserOption("Gameplay", "AutoEndTurn"));
		UserConfiguration.SetValue("CityRangeAttackTurnBlocking",	Options.GetUserOption("Gameplay", "CityRangeAttackTurnBlocking"));
		UserConfiguration.SetValue("TutorialLevel",					Options.GetUserOption("Gameplay", "TutorialLevel"));
		UserConfiguration.SetValue("EdgePan",						Options.GetUserOption("Gameplay", "EdgePan"));
        UserConfiguration.SetValue("AutoProdQueue", 				Options.GetUserOption("Gameplay", "AutoProdQueue"));

		UserConfiguration.SetValue("AutoUnitCycle",		Options.GetUserOption("Gameplay", "AutoUnitCycle"));
		UserConfiguration.SetValue("RibbonStats",		Options.GetUserOption("Interface", "RibbonStats"));
		UserConfiguration.SetValue("PlotTooltipDelay",	Options.GetUserOption("Interface", "PlotTooltipDelay"));
		UserConfiguration.SetValue("ChatTextValue",		Options.GetUserOption("Interface", "ChatTextValue"));
		UserConfiguration.SetValue("ScrollSpeed",		Options.GetUserOption("Interface", "ScrollSpeed"));
		UserConfiguration.SetValue("ScrollTextSpeed",	Options.GetUserOption("Interface", "ScrollTextSpeed"));


        -- Apply the graphics options (modifies in-memory values and modifies the engine, but does not save to disk)
        local bSuccess = Options.ApplyGraphicsOptions();

        -- tell the colorblindness adapatation code to switch to the new base palette 
		-- Do not do this if the game has started as it will reset player colors.
		if(not IsInGame()) then
			UI.RefreshColorSet();   
		end

		UI.TouchEnableChanged();

        -- Re-populate the graphics options to update any settings that the engine had to modify from the user's selected values
	    PopulateGraphicsOptions();

        -- Show the resolution acknowledgment pop-up
        if bSuccess then
			if _PromptResolutionAck then
				_kPopupDialog:AddText(Locale.Lookup("LOC_OPTIONS_RESOLUTION_OK"));
				_kPopupDialog:AddButton(Locale.Lookup("LOC_OPTIONS_RESET_OPTIONS_POPUP_YES"), 
					function() 
						KeepGraphicsChanges(); 
						UserConfiguration.SaveCheckpoint();
					end);
				_kPopupDialog:AddButton(Locale.Lookup("LOC_OPTIONS_RESET_OPTIONS_POPUP_NO"), function() RevertGraphicsChanges(); end);
				_kPopupDialog:AddCountDown(15, function() RevertGraphicsChanges(); end );
				_kPopupDialog:Open();
			else
				KeepGraphicsChanges();
				UserConfiguration.SaveCheckpoint();
			end
        end

		-- Save game config options if they have been modified
		if m_pendingGameConfigChanges and table.count(m_pendingGameConfigChanges) > 0 then
			for group, values in pairs(m_pendingGameConfigChanges) do
				for id, value in pairs(values) do
					BASE_Config_Write(SetupParameters, group, id, value);
				end
			end
			Network.BroadcastGameConfig();
		end

		Controls.ConfirmButton:SetDisabled(true);
        _PromptResolutionAck = false;
    end

	if(_PromptRestartApp) then
		_kPopupDialog:AddText(Locale.Lookup("LOC_OPTIONS_CHANGES_REQUIRE_APP_RESTART"));
		_kPopupDialog:AddButton(Locale.Lookup("LOC_OPTIONS_RESET_OPTIONS_POPUP_OK"), function() ConfirmChanges(); end); 
		_kPopupDialog:Open();
		Controls.ConfirmButton:SetDisabled(true);

	elseif(_PromptRestartGame and IsInGame()) then
		_kPopupDialog:AddText(Locale.Lookup("LOC_OPTIONS_CHANGES_REQUIRE_GAME_RESTART"));
		_kPopupDialog:AddButton(Locale.Lookup("LOC_OPTIONS_RESET_OPTIONS_POPUP_OK"), function() ConfirmChanges(); end);
		_kPopupDialog:Open();
	else
		ConfirmChanges();
	end
end

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function PopulateComboBox(control, values, selected_value, selection_handler, is_locked)

	if (is_locked == nil) then
		is_locked = false;
	end

	control:ClearEntries();
	for i, v in ipairs(values) do
		local instance = {};
		control:BuildEntry( "InstanceOne", instance );
		instance.Button:SetVoid1(i);
        instance.Button:LocalizeAndSetText(v[1]);

		if(v[2] == selected_value) then
			local button = control:GetButton();
            button:LocalizeAndSetText(v[1]);
		end
	end
	control:CalculateInternals();	
		
	control:SetDisabled(is_locked ~= false);

	if(selection_handler) then
		control:GetButton():RegisterCallback(Mouse.eMouseEnter, function()
            UI.PlaySound("Main_Menu_Mouse_Over");
		end);
		control:RegisterSelectionCallback(
			function(voidValue1, voidValue2, control)
				local option = values[voidValue1];

				local button = control:GetButton();
                button:LocalizeAndSetText(option[1]);
								
				selection_handler(option[2]);
			end
		);
	end
    	
end

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function PopulateCheckBox(control, current_value, check_handler, is_locked)
    
    if (is_locked == nil) then
		is_locked = false;
	end

    if(current_value == 0) then
        control:SetSelected(false);
    else
        control:SetSelected(true);
    end

    control:SetDisabled(is_locked ~= false);

    if(check_handler) then
        control:RegisterCallback(Mouse.eLClick, 
            function()
			    local selected = not control:IsSelected();
			    control:SetSelected(selected);
                check_handler(selected);
            end
        );
		control:RegisterCallback(Mouse.eMouseEnter, function()
            UI.PlaySound("Main_Menu_Mouse_Over");
		end);
    end

end

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function PopulateEditBox(control, current_value, commit_handler, is_locked)
    
    if (is_locked == nil) then
		is_locked = false;
	end

	control:SetText(current_value);
    control:SetDisabled(is_locked ~= false);

    control:RegisterMouseEnterCallback(function()
        UI.PlaySound("Main_Menu_Mouse_Over");
    end);

    if(commit_handler) then
        control:RegisterCommitCallback( 
            function(editString)
                commit_handler(editString);
            end
        );
    end

end

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function InvertOptionInt(option)

    if(option == 0) then
        return 1;
    else
        return 0;
    end

end

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function ImpactValueToSliderStep(slider, impact_value)

    if(impact_value == -1) then
        return slider:GetNumSteps();
    else
        return impact_value;
    end
end

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function SliderStepToImpactValue(slider, slider_step)

    if(slider_step == slider:GetNumSteps()) then
        return -1;
    else
        return slider_step;
    end
end

-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
local TIME_SCALE = 23.0 + (59.0 / 60.0); -- 11:59 PM
function UpdateTimeLabel(value)
	local iHours = math.floor(value);
	local iMins  = math.floor((value - iHours) * 60);
	local meridiem = "";

	if (UserConfiguration.GetClockFormat() == 0) then
		meridiem = " am";
		if ( iHours >= 12 ) then
			meridiem = " pm";
			if( iHours > 12 ) then iHours = iHours - 12; end
		end
		if( iHours < 1 ) then iHours = 12; end
	end

	local strTime = string.format("%.2d:%.2d%s", iHours, iMins, meridiem);
	Controls.TODText:SetText(strTime);
end

-- Change the state of the resolution pulldown based on whether we have selected borderless mode or not
function AdjustResolutionPulldown(window_mode, is_in_game )
	
	local named_modes = {};
	local modes = Options.GetAvailableDisplayModes();

	for i, v in ipairs(modes) do
		local s = v.Width .. "x" .. v.Height;
		if( window_mode == FULLSCREEN_OPTION) then
			s = s .. " (" .. v.RefreshRate .. " Hz)";
		end
		named_modes[s] = v;
	end

	local indexed_modes = {};
	for k, v in pairs(named_modes) do
		table.insert(indexed_modes, {k, v});
	end
	table.sort(indexed_modes, function(a, b) return a[1] > b[1]; end);

	--remove duplicate modes if in windowed (same res, different refresh rate)
	local final_indexed_modes = {};
	if( window_mode == WINDOWED_OPTION ) then
		local last = "";
		for i,v in ipairs(indexed_modes) do
			if( v[1] ~= last ) then
				table.insert(final_indexed_modes, v );
			end
			last = v[1];
		end
	else
		final_indexed_modes = indexed_modes;
	end

    Controls.ResolutionPullDown:ClearEntries();
	for i, v in ipairs(final_indexed_modes) do
		local instance = {};
		Controls.ResolutionPullDown:BuildEntry( "InstanceOne", instance );
		instance.Button:SetVoid1(i);
		instance.Button:SetText(v[1]);
	end
	Controls.ResolutionPullDown:CalculateInternals();

	Controls.ResolutionPullDown:RegisterSelectionCallback(
		function(voidValue1, voidValue2, control)
			local option = final_indexed_modes[voidValue1];

			local resolution_button = control:GetButton();
			resolution_button:SetText(option[1]);

			Options.SetAppOption("Video", "RenderWidth", option[2].Width);
			Options.SetAppOption("Video", "RenderHeight", option[2].Height);
			Options.SetGraphicsOption("Video", "RefreshRateInHz", option[2].RefreshRate);

            local fullscreen_option = Options.GetAppOption("Video", "FullScreen");
            _PromptResolutionAck = (fullscreen_option == FULLSCREEN_OPTION);
			Controls.ConfirmButton:SetDisabled(false);
		end
	);
	
	local current_width = Options.GetAppOption("Video", "RenderWidth");
	local current_height = Options.GetAppOption("Video", "RenderHeight");
	local refresh_rate = Options.GetGraphicsOption("Video", "RefreshRateInHz");
	
	local resolution_button = Controls.ResolutionPullDown:GetButton();
	if( window_mode ~= FULLSCREEN_OPTION ) then
		resolution_button:SetText(current_width .. "x" .. current_height);
	else
		resolution_button:SetText(current_width .. "x" .. current_height .. " (" .. refresh_rate .. " Hz)");
	end

	local debug_enabled = Options.GetAppOption("Debug", "EnableDebugMenu");	-- When debugging allow game resolution change. TODO: Evaluate allowing change for everyone.
    if is_in_game and debug_enabled==0 then
        Controls.ResolutionPullDown:SetDisabled(true);
    else
        if(window_mode == BORDERLESS_OPTION) then
            Controls.ResolutionPullDown:SetDisabled(true);
            local resolution_button = Controls.ResolutionPullDown:GetButton();
	        local display_width  = Options.GetDisplayWidth();
            local display_height = Options.GetDisplayHeight();
            resolution_button:SetText(display_width .. "x" .. display_height );
        else
            Controls.ResolutionPullDown:SetDisabled(false);
            local current_width = Options.GetAppOption("Video", "RenderWidth");
	        local current_height = Options.GetAppOption("Video", "RenderHeight");
	        local refresh_rate = Options.GetGraphicsOption("Video", "RefreshRateInHz");
	
	        local resolution_button = Controls.ResolutionPullDown:GetButton();
			local resolution_text = current_width .. "x" .. current_height;
			if( window_mode == FULLSCREEN_OPTION ) then
				resolution_text = resolution_text .. " (" .. refresh_rate .. " Hz)";
			end
	        resolution_button:SetText(resolution_text);
        end

    end

end



-------------------------------------------------------------------------------
--
-------------------------------------------------------------------------------
function PopulateGraphicsOptions()
    
    
    local tickInterval_options =
    {
        {"LOC_OPTIONS_DISABLED", 0},        
        {"LOC_OPTIONS_TICK_INTERVAL_20_FPS", 49},
        {"LOC_OPTIONS_TICK_INTERVAL_30_FPS", 32},
        {"LOC_OPTIONS_TICK_INTERVAL_60_FPS", 16},
    };

	local windowed_options =
    {
		{"LOC_OPTIONS_WINDOW_MODE_WINDOWED", WINDOWED_OPTION},
		{"LOC_OPTIONS_WINDOW_MODE_FULLSCREEN", FULLSCREEN_OPTION},
	};
	if not IsMacBuild() then
		-- The Aspyr macOS build has no borderless window mode.
		table.insert(windowed_options, {"LOC_OPTIONS_WINDOW_MODE_BORDERLESS", BORDERLESS_OPTION});
	end

	local uiscale_options =
    {
        {"LOC_OPTIONS_100_PERCENT", 0.0},        
        {"LOC_OPTIONS_150_PERCENT", 0.5},
        {"LOC_OPTIONS_200_PERCENT", 1.0}
    };

    local performanceImpact_options =
    { 
        [0]="LOC_OPTIONS_MINIMUM",
            "LOC_OPTIONS_LOW", 
            "LOC_OPTIONS_MEDIUM",
            "LOC_OPTIONS_HIGH",
			"LOC_OPTIONS_ULTRA",
            "LOC_OPTIONS_CUSTOM"
    };

    local memoryImpact_options =
    { 
        [0]="LOC_OPTIONS_MINIMUM",
            "LOC_OPTIONS_LOW", 
            "LOC_OPTIONS_MEDIUM",
            "LOC_OPTIONS_HIGH",
			"LOC_OPTIONS_ULTRA",
            "LOC_OPTIONS_CUSTOM"
    };

	local msaa_options =
    {
		{"LOC_OPTIONS_DISABLED", {1,  0}},
		{"LOC_OPTIONS_MSAA_2X",  {2,  0}},
		{"LOC_OPTIONS_MSAA_4X",  {4,  0}},
		{"LOC_OPTIONS_MSAA_8X",  {8,  0}},
		{"LOC_OPTIONS_MSAA_16X", {16, 0}},
		{"LOC_OPTIONS_MSAA_32X", {32, 0}},
	};

    local csaa_options =
    {
		{"LOC_OPTIONS_CSAA_2X",  {2,  4}},
		{"LOC_OPTIONS_CSAA_4X",  {4,  8}},
		{"LOC_OPTIONS_CSAA_8X",  {8,  16}},
		{"LOC_OPTIONS_CSAA_16X", {16, 32}},
	};

    local eqaa_options =
    {
		{"LOC_OPTIONS_EQAA_2X",  {2,  4}},
		{"LOC_OPTIONS_EQAA_4X",  {4,  8}},
		{"LOC_OPTIONS_EQAA_8X",  {8,  16}},
		{"LOC_OPTIONS_EQAA_16X", {16, 32}},
	};

    local vfx_options =
    {
        {"LOC_OPTIONS_LOW", 0},
        {"LOC_OPTIONS_HIGH", 1}
    };

    local aoResolution_options =
    {
        {"1024x1024", 1024},
        {"2048x2048", 2048},
    };

    local shadowResolution_options =
    {
        {"2048x2048", 2048},
        {"4096x4096", 4096},
    };

    local fowMaskResolution_options =
    {
        {"512x512", 512},
        {"1024x1024", 1024},
    };

	local terrainQuality_options =
    {
		{"LOC_OPTIONS_LOW_MEMORY_OPTIMIZED", 0},
		{"LOC_OPTIONS_LOW_PERFORMANCE_OPTIMIZED", 1},
		{"LOC_OPTIONS_MEDIUM_MEMORY_OPTIMIZED", 2},
		{"LOC_OPTIONS_MEDIUM_PERFORMANCE_OPTIMIZED", 3},
		{"LOC_OPTIONS_HIGH", 4},
	};

    local reflectionPasses_options =
    {
		{"LOC_OPTIONS_DISABLED", 0},
		{"LOC_OPTIONS_REFLECTION_1PASS", 1},
		{"LOC_OPTIONS_REFLECTION_2PASSES", 2},
		{"LOC_OPTIONS_REFLECTION_3PASSES", 3},
		{"LOC_OPTIONS_REFLECTION_4PASSES", 4},
	};
	
	local leaderQuality_options =
	{
		{"LOC_OPTIONS_LEADERS_STATIC", 0},
		{"LOC_OPTIONS_LOW",      1},
		{"LOC_OPTIONS_MEDIUM",   2},
		{"LOC_OPTIONS_HIGH",     3},
	}

    -------------------------------------------------------------------------------
    -- Main Options
    -------------------------------------------------------------------------------

    local is_in_game = Options.IsAppInMainMenuState() == 0;
    if m_debugAlwaysAllowAllOptions then
        is_in_game = false
    end

    -- Adapter
    local adapters = Options.GetAvailableDisplayAdapters();

    Controls.AdapterPullDown:ClearEntries();
	for i, v in pairs(adapters) do
		local instance = {};
		Controls.AdapterPullDown:BuildEntry( "InstanceOne", instance );
		instance.Button:SetVoid1(i);
		instance.Button:SetText(v);
	end
	Controls.AdapterPullDown:CalculateInternals();

    local adapter_index = Options.GetAppOption("Video", "DeviceID");

    local adapter_button = Controls.AdapterPullDown:GetButton();
	adapter_button:SetText(adapters[adapter_index]);

    Controls.AdapterPullDown:RegisterSelectionCallback(
		function(voidValue1, voidValue2, control)
			local adapter_button = control:GetButton();
			adapter_button:SetText(adapters[voidValue1]);

			Options.SetAppOption("Video", "DeviceID", voidValue1);
			Controls.ConfirmButton:SetDisabled(false);
            _PromptRestartApp = true;
		end
	);

    -- Multi-GPU        
    local bMGPUValue = 0;
    if Options.GetGraphicsOption("DX12", "EnableSplitScreenMultiGPU") == 1 then
        bMGPUValue = 1;
    end

    if Controls.MultiGPUCheckbox ~= nil then	-- absent from the Aspyr macOS Options.xml
    PopulateCheckBox(Controls.MultiGPUCheckbox, bMGPUValue,
        function(option)
            Options.SetGraphicsOption("DX12", "EnableSplitScreenMultiGPU", option);
			Controls.ConfirmButton:SetDisabled(false);
            _PromptRestartApp = true;
        end
    );
    Controls.MultiGPUCheckbox:SetDisabled( Options.IsMultiNodeGPU() == 0 );
    end

	-- UI Upscaling
	local available_scales = {};
	for k, v in pairs(uiscale_options) do
		if (Options.IsUIUpscaleAllowed(v[2] + 1.0)) then
			table.insert(available_scales, v);
		end
	end
	
    Controls.UIScalePulldown:ClearEntries();
    PopulateComboBox(Controls.UIScalePulldown, available_scales, Options.GetAppOption("Video", "UIUpscale"), 
        function(option)
	    	Options.SetAppOption("Video", "UIUpscale", option);
			Controls.ConfirmButton:SetDisabled(false);
	    end
    );
	Controls.UIScalePulldown:SetDisabled( not Options.IsUIUpscaleAllowed() );

    -- Performance Impact
    local performance_customStep = Controls.PerformanceSlider:GetNumSteps();
    local memory_customStep = Controls.MemorySlider:GetNumSteps();

    local performance_sliderStep = ImpactValueToSliderStep(Controls.PerformanceSlider, Options.GetGraphicsOption("Video", "PerformanceImpact"));
    
    Controls.PerformanceSlider:SetStep(performance_sliderStep);
    Controls.PerformanceValue:LocalizeAndSetText(performanceImpact_options[performance_sliderStep]);

    local performance_sliderValue = Controls.PerformanceSlider:GetValue();

    Controls.PerformanceSlider:RegisterSliderCallback(
    	function(option)
        
            -- Guard against multiple calls with the same value
            if(performance_sliderValue ~= option) then

                -- This has to happen before SetStepAndCall(), otherwise we get into an endless loop
                performance_sliderValue = option;

                -- We can't rely on option, because it is a float value [0.0 .. 1.0] and we need the step integer number
                performance_sliderStep = Controls.PerformanceSlider:GetStep();

                -- Update the option set with the new preset, which updates all other options (see OptionSet::ProcessExternally())
                Options.SetGraphicsOption("Video", "PerformanceImpact", SliderStepToImpactValue(Controls.PerformanceSlider, performance_sliderStep));
				Controls.ConfirmButton:SetDisabled(false);

                -- Update the text description
                Controls.PerformanceValue:LocalizeAndSetText(performanceImpact_options[performance_sliderStep]);

                if(performance_sliderStep ~= performance_customStep) then

                    if(Controls.MemorySlider:GetStep() == memory_customStep) then
                        -- The memory slider is set to "custom", so reset it to its default value
                        Controls.MemorySlider:SetStepAndCall(ImpactValueToSliderStep(Controls.MemorySlider, Options.GetGraphicsDefault("Video", "MemoryImpact")));
                    end

                    -- Update all settings in the UI if the performance impact changed to something other than "custom"
                    PopulateGraphicsOptions();

                else
                    -- The performance slider is set to "custom", so set the memory slider to "custom" as well
                    Controls.MemorySlider:SetStepAndCall(memory_customStep);
                end
                
            end
    	end
    );

    -- Memory Impact
    local memory_sliderStep = ImpactValueToSliderStep(Controls.MemorySlider, Options.GetGraphicsOption("Video", "MemoryImpact"));
    
    Controls.MemorySlider:SetStep(memory_sliderStep);
    Controls.MemoryValue:LocalizeAndSetText(memoryImpact_options[memory_sliderStep]);

    local memory_sliderValue = Controls.MemorySlider:GetValue();

    Controls.MemorySlider:RegisterSliderCallback(
    	function(option)
            
            -- Guard against multiple calls with the same value
            if(memory_sliderValue ~= option) then

                -- This has to happen before SetStepAndCall(), otherwise we get into an endless loop
                memory_sliderValue = option;

                -- We can't rely on option, because it is a float value [0.0 .. 1.0] and we need the step integer number
                memory_sliderStep = Controls.MemorySlider:GetStep();

                -- Update the option set with the new preset, which updates all other options (see OptionSet::ProcessExternally())
                Options.SetGraphicsOption("Video", "MemoryImpact", SliderStepToImpactValue(Controls.MemorySlider, memory_sliderStep));
				Controls.ConfirmButton:SetDisabled(false);

                -- Update the text description
                Controls.MemoryValue:LocalizeAndSetText(memoryImpact_options[memory_sliderStep]);

                if(memory_sliderStep ~= memory_customStep) then

                    if(Controls.PerformanceSlider:GetStep() == performance_customStep) then
                        -- The performance slider is set to "custom", so reset it to its default
                        Controls.PerformanceSlider:SetStepAndCall(ImpactValueToSliderStep(Controls.PerformanceSlider, Options.GetGraphicsDefault("Video", "PerformanceImpact")));
                    end

                    -- Update all settings in the UI if the memory impact changed to something other than "custom"
                    PopulateGraphicsOptions();

                else
                    -- The memory slider is set to "custom", so set the performance slider to "custom" as well
                    Controls.PerformanceSlider:SetStepAndCall(performance_customStep);
                end
                
            end
    	end
    );

    -------------------------------------------------------------------------------
    -- Advanced Settings
    -------------------------------------------------------------------------------

    -- VSync
    PopulateCheckBox(Controls.VSyncEnabledCheckbox, Options.GetGraphicsOption("Video", "VSync"),
        function(option)
            Options.SetGraphicsOption("Video", "VSync", option);
			Controls.ConfirmButton:SetDisabled(false);
        end
    );
	
    -- Tick Interval
    PopulateComboBox(Controls.TickIntervalPullDown, tickInterval_options, Options.GetAppOption("Performance", "TickIntervalInMS"), 
        function(option)
	    	Options.SetAppOption("Performance", "TickIntervalInMS", option);
			Controls.ConfirmButton:SetDisabled(false);
	    end
    );
    
    -- Fullscreen
	PopulateComboBox(Controls.FullScreenPullDown, windowed_options,  Options.GetAppOption("Video", "FullScreen"), 
        function(option)
		    Options.SetAppOption("Video", "FullScreen", option);

            -- In borderless mode, snap width/height to desktop size
            if option == BORDERLESS_OPTION then
            	Options.SetAppOption("Video", "RenderWidth",  Options.GetDisplayWidth());
			    Options.SetAppOption("Video", "RenderHeight", Options.GetDisplayHeight());
            end

            AdjustResolutionPulldown(option, is_in_game )

            _PromptResolutionAck = (option == FULLSCREEN_OPTION);
			Controls.ConfirmButton:SetDisabled(false);
	    end
    );	

    -- MSAA
    local nMaxMSAACount = UI.GetMaxMSAACount();
    
    local availableMSAAOptions = {};
	for i, v in ipairs(msaa_options) do
        local bValid = UI.CanHaveMSAAQuality(v[2][1], v[2][2])
        if(bValid) then
			table.insert(availableMSAAOptions, {v[1], v[2]});
        end
	end

    local ihvMSAAModes = nil;
    if UI.IsVendorAMD() then
        ihvMSAAModes = eqaa_options;
    elseif UI.IsVendorNVIDIA() then
        ihvMSAAModes = csaa_options;
    end

    if ihvMSAAModes ~= nil then
        for i, v in ipairs(ihvMSAAModes) do
            local bValid = UI.CanHaveMSAAQuality(v[2][1], v[2][2])
            if(bValid) then
			    table.insert(availableMSAAOptions, {v[1], v[2]});
            end
	    end
    end

    local nMSAACount = Options.GetGraphicsOption("Video", "MSAA");
    if nMSAACount == -1 then
        nMSAACount = nMaxMSAACount;
    end
    local nMSAAQuality = Options.GetGraphicsOption("Video", "MSAAQuality");

    -- PopulateComboBox() does a "pointer" compare with non POD, so we have to find the current sample / quality in the MSAA tables
    -- so that we can pass it into PopulateComboBox()
    local msaaValue = msaa_options[1][2];
    if nMSAAQuality == 0 then
        for i, v in ipairs(msaa_options) do
            if v[2][1] == nMSAACount and v[2][2] == nMSAAQuality then
                msaaValue = v[2];
                break;
            end
        end
    elseif ihvMSAAModes ~= nil then
        for i, v in ipairs(ihvMSAAModes) do
            if v[2][1] == nMSAACount and v[2][2] == nMSAAQuality then
                msaaValue = v[2];
                break;
            end
        end
    end

    PopulateComboBox(Controls.MSAAPullDown, availableMSAAOptions, msaaValue,
        function(option)
            Options.SetGraphicsOption("Video", "MSAA", option[1]);              -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
            Options.SetGraphicsOption("Video", "MSAAQuality", option[2]);
			Controls.ConfirmButton:SetDisabled(false);
	    end
    );

    -- High-Resolution Asset Textures
    PopulateCheckBox(Controls.AssetTextureResolutionCheckbox, InvertOptionInt(Options.GetGraphicsOption("Video", "ReducedAssetTextures")),
        function(option)
            Controls.MemorySlider:SetStepAndCall(memory_customStep);                -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            Options.SetGraphicsOption("Video", "ReducedAssetTextures", not option); -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
            _PromptRestartGame = true;
        end
    );

    -- High-Quality Visual Effects
    PopulateComboBox(Controls.VFXDetailLevelPullDown, vfx_options, Options.GetGraphicsOption("General", "VFXDetailLevel"), 
        function(option)
            Controls.PerformanceSlider:SetStepAndCall(performance_customStep);  -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
		    Options.SetGraphicsOption("General", "VFXDetailLevel", option);     -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
	    end
    );
	
    -------------------------------------------------------------------------------
    -- Advanced Settings - Lighting
    -------------------------------------------------------------------------------
    
    -- Bloom Enabled
    PopulateCheckBox(Controls.LightingBloomEnabledCheckbox, Options.GetGraphicsOption("Bloom", "EnableBloom"),
        function(option)
            Controls.PerformanceSlider:SetStepAndCall(performance_customStep);  -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            Options.SetGraphicsOption("Bloom", "EnableBloom", option);          -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
        end
    );

    -- Dynamic Lighting Enabled
    PopulateCheckBox(Controls.LightingDynamicLightingEnabledCheckbox, Options.GetGraphicsOption("DynamicLighting", "EnableDynamicLighting"),
        function(option)
            Controls.PerformanceSlider:SetStepAndCall(performance_customStep);              -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            Options.SetGraphicsOption("DynamicLighting", "EnableDynamicLighting", option);  -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
        end
    );
    
    -------------------------------------------------------------------------------
    -- Advanced Settings - Shadows
    -------------------------------------------------------------------------------

    -- Shadows Enabled
    PopulateCheckBox(Controls.ShadowsEnabledCheckbox, Options.GetGraphicsOption("Shadows", "EnableShadows"),
        function(option)
            Controls.PerformanceSlider:SetStepAndCall(performance_customStep);  -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            Options.SetGraphicsOption("Shadows", "EnableShadows", option);      -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
            Controls.ShadowsResolutionPullDown:SetDisabled(not option);
			Controls.ConfirmButton:SetDisabled(false);
        end
    );

    -- Shadow Resolution
    PopulateComboBox(Controls.ShadowsResolutionPullDown, shadowResolution_options, Options.GetGraphicsOption("Video", "ShadowMapResolution"), 
        function(option)
            Controls.MemorySlider:SetStepAndCall(memory_customStep);            -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
		    Options.SetGraphicsOption("Video", "ShadowMapResolution", option);  -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
	    end,
        Options.GetGraphicsOption("Shadows", "EnableShadows") == 0
    );

	-- Cloud Shadows Enabled
	PopulateCheckBox(Controls.CloudShadowsEnabledCheckbox, Options.GetGraphicsOption("CloudShadows", "EnableCloudShadows"),
        function(option)
            Controls.PerformanceSlider:SetStepAndCall(performance_customStep);  -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            Options.SetGraphicsOption("CloudShadows", "EnableCloudShadows", option);      -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
        end
    );
    -------------------------------------------------------------------------------
    -- Advanced Settings - Overlay
    -------------------------------------------------------------------------------

    -- Overlay Resolution
    
    -- Screen-Space Overlay Enabled
    PopulateCheckBox(Controls.SSOverlayEnabledCheckbox, Options.GetGraphicsOption("General", "ScreenSpaceOverlay"),
        function(option)
            Controls.PerformanceSlider:SetStepAndCall(performance_customStep);  -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            Options.SetGraphicsOption("General", "ScreenSpaceOverlay", option); -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
        end
    );
        
    -------------------------------------------------------------------------------
    -- Advanced Settings - Terrain
    -------------------------------------------------------------------------------

    -- Terrain Quality
	PopulateComboBox(Controls.TerrainQualityPullDown, terrainQuality_options, Options.GetGraphicsOption("Terrain", "TerrainQuality"), 
        function(option)
             Controls.PerformanceSlider:SetStepAndCall(performance_customStep); -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
	    	 Options.SetGraphicsOption("Terrain", "TerrainQuality", option);    -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			 Controls.ConfirmButton:SetDisabled(false);
	    	 _PromptRestartGame = true;
	    end
    );

    -- Terrain Synthesis
    local terrainSynthesis_option = Options.GetGraphicsOption("Terrain", "TerrainSynthesisDetailLevel");

    -- 1 = full-res, 2 = low-res, because of course.
    if(terrainSynthesis_option == 2) then 
        terrainSynthesis_option = 0;
    end

    PopulateCheckBox(Controls.TerrainSynthesisCheckbox, terrainSynthesis_option,
        function(option)
            Controls.PerformanceSlider:SetStepAndCall(performance_customStep);  -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
            -- 1 = full-res, 2 = low-res, because of course.
            if(option) then
                Options.SetGraphicsOption("Terrain", "TerrainSynthesisDetailLevel", 1);
            else
                Options.SetGraphicsOption("Terrain", "TerrainSynthesisDetailLevel", 2);
            end

			Controls.ConfirmButton:SetDisabled(false);
            _PromptRestartGame = true;
        end
    );

    -- High-Resolution Textures
    PopulateCheckBox(Controls.TerrainTextureResolutionCheckbox, InvertOptionInt(Options.GetGraphicsOption("Terrain", "ReducedTerrainMaterials")),
        function(option)
            Controls.MemorySlider:SetStepAndCall(memory_customStep);                        -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            Options.SetGraphicsOption("Terrain", "ReducedTerrainMaterials", not option);    -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
        end
    );

    -- Low-quality Shader
    PopulateCheckBox(Controls.TerrainShaderCheckbox, InvertOptionInt(Options.GetGraphicsOption("Terrain", "LowQualityTerrainShader")),
        function(option)
            Controls.PerformanceSlider:SetStepAndCall(performance_customStep);              -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            Options.SetGraphicsOption("Terrain", "LowQualityTerrainShader", not option);    -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset

            Controls.TerrainAOEnabledCheckbox:SetDisabled(not option);
            
            local bAODropDownEnabled = option and Options.GetGraphicsOption("AO", "EnableAO") == 1;
            Controls.TerrainAOResolutionPullDown:SetDisabled(not bAODropDownEnabled);
			Controls.ConfirmButton:SetDisabled(false);
        end
    );

    -- Ambient Occlusion Enabled
    PopulateCheckBox(Controls.TerrainAOEnabledCheckbox, Options.GetGraphicsOption("AO", "EnableAO"),
        function(option)
            Controls.PerformanceSlider:SetStepAndCall(performance_customStep);  -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            Options.SetGraphicsOption("AO", "EnableAO", option);                -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
            Controls.TerrainAOResolutionPullDown:SetDisabled(not option);
        end,
        Options.GetGraphicsOption("Terrain", "LowQualityTerrainShader") == 1
    );

    -- Ambient Occlusion Render and Depth Resolutions
    PopulateComboBox(Controls.TerrainAOResolutionPullDown, aoResolution_options, Options.GetGraphicsOption("Video", "AORenderResolution"), 
        function(option)
            Controls.MemorySlider:SetStepAndCall(memory_customStep);            -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
		    Options.SetGraphicsOption("Video", "AORenderResolution", option);   -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
            Options.SetGraphicsOption("Video", "AODepthResolution", option);
			Controls.ConfirmButton:SetDisabled(false);
	    end,
        Options.GetGraphicsOption("AO", "EnableAO") == 0 or Options.GetGraphicsOption("Terrain", "LowQualityTerrainShader") == 1
    );

    -- Clutter Detail Level
    PopulateCheckBox(Controls.TerrainClutterCheckbox, Options.GetGraphicsOption("General", "ClutterDetailLevel"),
        function(option)
            Controls.PerformanceSlider:SetStepAndCall(performance_customStep);  -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            Options.SetGraphicsOption("General", "ClutterDetailLevel", option); -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
        end
    );

    -------------------------------------------------------------------------------
    -- Advanced Settings - Water
    -------------------------------------------------------------------------------

    -- Water Quality
    PopulateCheckBox(Controls.WaterResolutionCheckbox, InvertOptionInt(Options.GetGraphicsOption("General", "UseLowResWater")),
        function(option)
            Controls.MemorySlider:SetStepAndCall(memory_customStep);            -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            Options.SetGraphicsOption("General", "UseLowResWater", not option); -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
        end
    );

    -- Water Shader
    PopulateCheckBox(Controls.WaterShaderCheckbox, InvertOptionInt(Options.GetGraphicsOption("General", "UseLowQualityWaterShader")),
        function(option)
            -- Only high-quality water shader has reflections
            Controls.ReflectionPassesPullDown:SetDisabled(not option);

            Controls.PerformanceSlider:SetStepAndCall(performance_customStep);              -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            Options.SetGraphicsOption("General", "UseLowQualityWaterShader", not option);   -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
        end
    );

	-------------------------------------------------------------------------------
    -- Advanced Settings - Reflections
    -------------------------------------------------------------------------------

	 -- Screen-space Reflection Passes
    PopulateComboBox(Controls.ReflectionPassesPullDown, reflectionPasses_options, Options.GetGraphicsOption("General", "SSReflectPasses"), 
        function(option)
            Controls.PerformanceSlider:SetStepAndCall(performance_customStep);  -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
		    Options.SetGraphicsOption("General", "SSReflectPasses", option);    -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
		end,
		Options.GetGraphicsOption("General", "UseLowQualityWaterShader") == 1
    );

    -------------------------------------------------------------------------------
    -- Advanced Settings - Leaders
    -------------------------------------------------------------------------------

	-- Update the Motion Blur checkbox when leader quality changes
	local UpdateMotionBlurCheckbox = function(eLeaderQuality)
		if Controls.MotionBlurEnabledCheckbox == nil then return; end	-- absent from the Aspyr macOS Options.xml
		if UI.LeaderQualityAllowsMotionBlur(eLeaderQuality) then
			local bEnabled = Options.GetGraphicsOption("Leaders", "EnableMotionBlur") ~= 0;
			Controls.MotionBlurEnabledCheckbox:SetDisabled(false);
			Controls.MotionBlurEnabledCheckbox:SetSelected(bEnabled);
		else
			Controls.MotionBlurEnabledCheckbox:SetSelected(false);
			Controls.MotionBlurEnabledCheckbox:SetDisabled(true);
		end
	end

	-- Leader Quality
    PopulateComboBox(Controls.LeaderQualityPullDown, leaderQuality_options, Options.GetGraphicsOption("Leaders", "Quality"), 
        function(option)
            Controls.PerformanceSlider:SetStepAndCall(performance_customStep);  -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
		    Options.SetGraphicsOption("Leaders", "Quality", option);     -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			if (UI.LeaderQualityRequiresRestart(option)) then
				_PromptRestartGame = true;
			end
			UpdateMotionBlurCheckbox(option);
			Controls.ConfirmButton:SetDisabled(false);
	    end
    );
    
    -- Leader Motion Blur
    if Controls.MotionBlurEnabledCheckbox ~= nil then	-- absent from the Aspyr macOS Options.xml
    PopulateCheckBox(Controls.MotionBlurEnabledCheckbox, Options.GetGraphicsOption("Leaders", "EnableMotionBlur"),
        function(option)
            Controls.MemorySlider:SetStepAndCall(memory_customStep);          -- It's enough to set just one of the Impact sliders to "custom", the logic sets the other one
            Options.SetGraphicsOption("Leaders", "EnableMotionBlur", option); -- First set the sliders to "custom", then set the new value, otherwise ProcessExternally() will overwrite the new value with a preset
			Controls.ConfirmButton:SetDisabled(false);
        end
    );
    end

    -- Disable things we aren't allowed to change when game is running
    Controls.UIScalePulldown:SetDisabled( is_in_game or (not Options.IsUIUpscaleAllowed()) )
    Controls.FullScreenPullDown:SetDisabled( is_in_game )
    Controls.TerrainSynthesisCheckbox:SetDisabled( is_in_game )
    Controls.TerrainQualityPullDown:SetDisabled( is_in_game )
	Controls.TerrainTextureResolutionCheckbox:SetDisabled( is_in_game )
	Controls.TerrainShaderCheckbox:SetDisabled( is_in_game )
    Controls.TerrainSynthesisCheckbox:SetDisabled( is_in_game )
    Controls.AdapterPullDown:SetDisabled( is_in_game )

    -- Put resolution dropdown in the right state for current borderless setting
    AdjustResolutionPulldown( Options.GetAppOption("Video", "FullScreen"), is_in_game )

	-- Put leader motion blur checkbox in right state for current leader quality setting
	UpdateMotionBlurCheckbox( Options.GetGraphicsOption("Leaders", "Quality") );
end

-------------------------------------------------------------------------------
-- "OMG This is so hard-coded."  Yep. It is.
-- This will be replaced w/ 'real' code eventually.    (... or will it :))
-------------------------------------------------------------------------------
function TemporaryHardCodedGoodness()

    local boolean_options = {
		{"LOC_OPTIONS_ENABLED", 1},
		{"LOC_OPTIONS_DISABLED", 0},
	};

	local tutorial_options = {
		{"LOC_OPTIONS_DISABLED", -1},
		{"LOC_OPTIONS_TUTORIAL_FAMILIAR_STRATEGY", 0},
		{"LOC_OPTIONS_TUTORIAL_FAMILIAR_CIVILIZATION", 1},
	};

	local currentTutorialLevel = Options.GetUserOption("Gameplay", "TutorialLevel");
	if(HasExpansion1() or currentTutorialLevel == 2) then
		table.insert(tutorial_options, {"LOC_OPTIONS_TUTORIAL_NEW_TO_XP1", 2});
	end

	local currentTutorialLevel = Options.GetUserOption("Gameplay", "TutorialLevel");
	if(HasExpansion2() or currentTutorialLevel == 3) then
		table.insert(tutorial_options, {"LOC_OPTIONS_TUTORIAL_NEW_TO_XP2", 3});
	end

	local autosave_settings = {
		{"1", 1},
		{"2", 2},
		{"3", 3},
		{"4", 4},
		{"5", 5},
		{"6", 6},
		{"7", 7},
		{"8", 8},
		{"9", 9},
		{"10", 10},
		{"50", 50},
		{"100", 100},
		{"LOC_OPTIONS_ALL_AUTOSAVES", 999999},
	};

	-- Quick note about language names.
	-- Not all languages return in upper-case.  This is because certain languages don't 
	-- upper-case language names! 
	-- However, since we are using them as single terms, we do want to title case it.
	local currentLanguage = Locale.GetCurrentLanguage();
	local currentLocale = currentLanguage and currentLanguage.Type or "en_US";


	local language_options = {};
	local languages = Locale.GetLanguages();

	for i, v in ipairs(languages) do
		table.insert(language_options, {
			Locale.Lookup("{1: title}", v.Name),
			v.Locale,
		});
	end
	
	function LangName(l)
		return Locale.Lookup("{1: title}", Locale.GetLanguageDisplayName(l, currentLocale));
	end

	local audio_language_options = {};
	local audioLanguages = Locale.GetAudioLanguages();

	for i, v in ipairs(audioLanguages) do
		table.insert(audio_language_options, {
			LangName(v.Locale), 
			v.AudioLanguage
		});
	end	

	local clock_options = {
		{"LOC_OPTIONS_12HOUR", 0},
		{"LOC_OPTIONS_24HOUR", 1},
	};

    local grab_options = {
		{"LOC_OPTIONS_NEVER", 0},
		{"LOC_OPTIONS_WINDOW_MODE_FULLSCREEN", 1},
		{"LOC_OPTIONS_ALWAYS", 2},
	};

	local ribbon_options = {
		{"LOC_OPTIONS_RIBBON_STATS_ALWAYS_HIDE", 0},
		{"LOC_OPTIONS_RIBBON_STATS_MOUSE_OVER", 1},
		{"LOC_OPTIONS_RIBBON_STATS_ALWAYS_SHOW", 2},
	}

	-- Pulldown options for PlayByCloudEndTurnBehavior.
	local playByCloud_endturn_options = {
		{"LOC_OPTIONS_PLAYBYCLOUD_END_TURN_BEHAVIOR_ASK_ME", PlayByCloudEndTurnBehaviorType.PBC_ENDTURN_ASK_ME},
		{"LOC_OPTIONS_PLAYBYCLOUD_END_TURN_BEHAVIOR_DO_NOTHING", PlayByCloudEndTurnBehaviorType.PBC_ENDTURN_DO_NOTHING},
		{"LOC_OPTIONS_PLAYBYCLOUD_END_TURN_BEHAVIOR_EXIT_TO_MAINMENU", PlayByCloudEndTurnBehaviorType.PBC_ENDTURN_EXIT_MAINMENU},	
	};

		-- Pulldown options for PlayByCloudClientReadyBehavior.
	local playByCloud_ready_options = {
		{"LOC_OPTIONS_PLAYBYCLOUD_READY_BEHAVIOR_ASK_ME", PlayByCloudReadyBehaviorType.PBC_READY_ASK_ME},
		{"LOC_OPTIONS_PLAYBYCLOUD_READY_BEHAVIOR_DO_NOTHING", PlayByCloudReadyBehaviorType.PBC_READY_DO_NOTHING},
		{"LOC_OPTIONS_PLAYBYCLOUD_READY_BEHAVIOR_EXIT_TO_LOBBY", PlayByCloudReadyBehaviorType.PBC_READY_EXIT_LOBBY},	
	};

	-- Pulldown options for ColorblindAdaptation.
	local colorblindAdaptation_options = {
		{"LOC_OPTIONS_CBADAPT_DO_NOTHING", 0},
		{"LOC_OPTIONS_CBADAPT_PROTANOPIA", 1},
		{"LOC_OPTIONS_CBADAPT_DEUTERANOPIA", 2},
		{"LOC_OPTIONS_CBADAPT_TRITANOPIA", 3},
	};

	-- Pulldown options for UseRGBLighting
	local lightingRGB_options = {
		{"LOC_OPTIONS_DISABLED", 0},
		{"LOC_OPTIONS_ENABLED", 1},
	};

	-- Populate the pull-downs because we can't do this in XML.
	--Gameplay
	PopulateComboBox(Controls.QuickCombatPullDown, boolean_options, Options.GetUserOption("Gameplay", "QuickCombat"), function(option)
		Options.SetUserOption("Gameplay", "QuickCombat", option);
		Controls.ConfirmButton:SetDisabled(false);
	end, 
	UserConfiguration.IsValueLocked("QuickCombat"));
	
	
	PopulateComboBox(Controls.QuickMovementPullDown, boolean_options, Options.GetUserOption("Gameplay", "QuickMovement"), function(option)
		Options.SetUserOption("Gameplay", "QuickMovement", option);
		Controls.ConfirmButton:SetDisabled(false);
	end,
	UserConfiguration.IsValueLocked("QuickMovement"));

	PopulateComboBox(Controls.AutoEndTurnPullDown, boolean_options, Options.GetUserOption("Gameplay", "AutoEndTurn"), function(option)
		Options.SetUserOption("Gameplay", "AutoEndTurn", option);
		Controls.ConfirmButton:SetDisabled(false);
	end,
	UserConfiguration.IsValueLocked("AutoEndTurn"));

	PopulateComboBox(Controls.CityRangeAttackTurnBlockingPullDown, boolean_options, Options.GetUserOption("Gameplay", "CityRangeAttackTurnBlocking"), function(option)
		Options.SetUserOption("Gameplay", "CityRangeAttackTurnBlocking", option);
		Controls.ConfirmButton:SetDisabled(false);
	end,
	UserConfiguration.IsValueLocked("CityRangeAttackTurnBlocking"));

	if Controls.TunerPullDown ~= nil then	-- absent from the Aspyr macOS Options.xml
	PopulateComboBox(Controls.TunerPullDown, boolean_options, Options.GetAppOption("Debug", "EnableTuner"), function(option)
		Options.SetAppOption("Debug", "EnableTuner", option);
		Controls.ConfirmButton:SetDisabled(false);
		_PromptRestartApp = true;
	end);	
	end

	-- Only steam supports the auto download of mods feature.
	if(Network.GetNetworkPlatform() == NetworkPlatform.NETWORK_PLATFORM_STEAM) then
		PopulateComboBox(Controls.AutoDownloadPullDown, boolean_options, Options.GetUserOption("Multiplayer", "AutoModDownload"), function(option)
			Options.SetUserOption("Multiplayer", "AutoModDownload", option);
			Controls.ConfirmButton:SetDisabled(false);
		end);	
	else
		Controls.AutoDownloadPullDown:SetHide(true);
		Controls.AutoDownloadLabel:SetHide(true);
	end

	PopulateComboBox(Controls.TutorialPullDown, tutorial_options, Options.GetUserOption("Gameplay", "TutorialLevel"), function(option)
		Options.SetUserOption("Gameplay", "TutorialLevel", option);
		Options.SetUserOption("Tutorial", "HasChosenTutorialLevel", 1);
		Controls.ConfirmButton:SetDisabled(false);
	end,
	UserConfiguration.IsValueLocked("TutorialLevel"));	

	PopulateComboBox(Controls.SaveFrequencyPullDown, autosave_settings, Options.GetUserOption("Gameplay", "AutoSaveFrequency"), function(option)
		Options.SetUserOption("Gameplay", "AutoSaveFrequency", option);
		Controls.ConfirmButton:SetDisabled(false);
	end);	

	PopulateComboBox(Controls.SaveKeepPullDown, autosave_settings, Options.GetUserOption("Gameplay", "AutoSaveKeepCount"), function(option)
		Options.SetUserOption("Gameplay", "AutoSaveKeepCount", option);
		Controls.ConfirmButton:SetDisabled(false);
	end);	

	local fTOD = Options.GetGraphicsOption("General", "DefaultTimeOfDay");
	Controls.TODSlider:SetValue(fTOD / TIME_SCALE);
	UpdateTimeLabel(fTOD);
    Controls.TODSlider:RegisterSliderCallback(function(value)
		local fTime = value * TIME_SCALE;
        Options.SetGraphicsOption("General", "DefaultTimeOfDay", fTime, 0);
        UI.SetAmbientTimeOfDay(fTime);
		UpdateTimeLabel(fTime);
		Controls.ConfirmButton:SetDisabled(false);
    end);

    PopulateCheckBox(Controls.TimeOfDayCheckbox, Options.GetGraphicsOption("General", "AmbientTimeOfDay"), function(option)
        Options.SetGraphicsOption("General", "AmbientTimeOfDay", option);
        UI.SetAmbientTimeOfDayAnimating(option);
		Controls.ConfirmButton:SetDisabled(false);
    end
    );

	Controls.HistoricMomentsAnimStack:SetHide(not HasExpansion1());
	if HasExpansion1() then
		PopulateCheckBox(Controls.HistoricMomentsAnimCheckbox, Options.GetUserOption("General", "PlayHistoricMomentAnimation"), function(option)
			Options.SetUserOption("Interface", "PlayHistoricMomentAnimation", option and 1 or 0);
			Controls.ConfirmButton:SetDisabled(false);
		end);
	end

	if Controls.TouchInputCheckbox ~= nil then	-- absent from the Aspyr macOS Options.xml
	PopulateCheckBox(Controls.TouchInputCheckbox, Options.GetAppOption("UI", "IsTouchScreenEnabled"), function(option)
		Options.SetAppOption("UI", "IsTouchScreenEnabled", option and 1 or 0);
		Controls.ConfirmButton:SetDisabled(false);
	end);
	end


	PopulateEditBox(Controls.LANPlayerNameEdit, Options.GetUserOption("Multiplayer", "LANPlayerName"), function(option)
		UserConfiguration.SetValue("LANPlayerName", option);
		Options.SetUserOption("Multiplayer", "LANPlayerName", option);
		Controls.ConfirmButton:SetDisabled(false);
	end,
	UserConfiguration.IsValueLocked("LANPlayerName"));

	-- PlayByCloud Webhook
	PopulateEditBox(Controls.PBCTurnWebhookEdit, Options.GetUserOption("Multiplayer", "TurnWebHookURL"), 
		function(option)
			Options.SetUserOption("Multiplayer", "TurnWebHookURL", option);
			Controls.ConfirmButton:SetDisabled(false);
		end
	);

	PopulateComboBox(Controls.TurnWebhookFreqPullDown, webhookFreq_options,  Options.GetUserOption("Multiplayer", "TurnWebHookFrequency"), 
        function(option)
		    Options.SetUserOption("Multiplayer", "TurnWebHookFrequency", option);
			Controls.ConfirmButton:SetDisabled(false);
	    end
    );	

	-- Language
	PopulateComboBox(Controls.DisplayLanguagePullDown, language_options, Options.GetAppOption("Language", "DisplayLanguage"), function(option)
		Options.SetAppOption("Language", "DisplayLanguage", option);
		Controls.ConfirmButton:SetDisabled(false);
		_PromptRestartApp = true;
	end);	

	PopulateComboBox(Controls.SpokenLanguagePullDown, audio_language_options, Options.GetAppOption("Language", "AudioLanguage"), function(option)
		Options.SetAppOption("Language", "AudioLanguage", option);
		Controls.ConfirmButton:SetDisabled(false);
		_PromptRestartApp = true;
	end);	

    PopulateCheckBox(Controls.EnableSubtitlesCheckbox, Options.GetAppOption("Language", "EnableSubtitles"), function(value)
        if (value == true) then
            Options.SetAppOption("Language", "EnableSubtitles", 1);
        else
            Options.SetAppOption("Language", "EnableSubtitles", 0);
        end
		Controls.ConfirmButton:SetDisabled(false);
    end);

    -- Sound
	Controls.MasterVolSlider:SetValue(Options.GetAudioOption("Sound", "Master Volume") / 100.0);
    Controls.MasterVolSlider:RegisterSliderCallback(
    	function(value)
            Options.SetAudioOption("Sound", "Master Volume", value * 100.0, 0);
			Controls.ConfirmButton:SetDisabled(false);
            UI.PlaySound("Bus_Feedback_Master");
    	end
    );

    Controls.MusicVolSlider:SetValue(Options.GetAudioOption("Sound", "Music Volume") / 100.0);
    Controls.MusicVolSlider:RegisterSliderCallback(
    	function(value)
            Options.SetAudioOption("Sound", "Music Volume", value * 100.0, 0);
			Controls.ConfirmButton:SetDisabled(false);
    	end
    );

    Controls.SFXVolSlider:SetValue(Options.GetAudioOption("Sound", "SFX Volume") / 100.0);
    Controls.SFXVolSlider:RegisterSliderCallback(
    	function(value)
            Options.SetAudioOption("Sound", "SFX Volume", value * 100.0, 0);
			Controls.ConfirmButton:SetDisabled(false);
            UI.PlaySound("Bus_Feedback_SFX");
    	end
    );

	Controls.AmbVolSlider:SetValue(Options.GetAudioOption("Sound", "Ambience Volume") / 100.0);
    Controls.AmbVolSlider:RegisterSliderCallback(
    	function(value)
            Options.SetAudioOption("Sound", "Ambience Volume", value * 100.0, 0);
			Controls.ConfirmButton:SetDisabled(false);
            UI.PlaySound("Bus_Feedback_Ambience");
    	end
    );

	Controls.SpeechVolSlider:SetValue(Options.GetAudioOption("Sound", "Speech Volume") / 100.0);
    Controls.SpeechVolSlider:RegisterSliderCallback(
    	function(value)
            Options.SetAudioOption("Sound", "Speech Volume", value * 100.0, 0);
			Controls.ConfirmButton:SetDisabled(false);
            UI.PlaySound("Bus_Feedback_Speech");
    	end
    );

    PopulateCheckBox(Controls.MuteFocusCheckbox, Options.GetAudioOption("Sound", "Mute Focus"),
        function(value)
            if (value == true) then
                Options.SetAudioOption("Sound", "Mute Focus", 1, 0);
            else
                Options.SetAudioOption("Sound", "Mute Focus", 0, 0);
            end
			Controls.ConfirmButton:SetDisabled(false);
        end
            );

        --    if (Options.GetAudioOption("Sound", "Mute Focus") == 0) then
        --        Controls.MuteFocusCheckbox:SetSelected(false);
        --    else
--        Controls.MuteFocusCheckbox:SetSelected(true);
--    end
--    Controls.MuteFocusCheckbox:RegisterCallback( Mouse.eLClick,
--        function(value)
--            if (value == true) then
--                Options.SetAudioOption("Sound", "Mute Focus", 1, 0);
--            else
--                Options.SetAudioOption("Sound", "Mute Focus", 0, 0);
--            end
--        end
--    );

    -- Interface
		PopulateComboBox(Controls.ClockFormat, clock_options, Options.GetUserOption("Interface", "ClockFormat"), function(option)
		UserConfiguration.SetValue("ClockFormat", option);
		Options.SetUserOption("Interface", "ClockFormat", option);
		Controls.ConfirmButton:SetDisabled(false);
	end,
	UserConfiguration.IsValueLocked("ClockFormat"));	

	PopulateComboBox(Controls.PlayByCloudEndTurnBehavior, playByCloud_endturn_options, Options.GetUserOption("Interface", "PlayByCloudEndTurnBehavior"), 
		function(option)
			Options.SetUserOption("Interface", "PlayByCloudEndTurnBehavior", option);
			Controls.ConfirmButton:SetDisabled(false);
		end
	);

		PopulateComboBox(Controls.PlayByCloudClientReadyBehavior, playByCloud_ready_options, Options.GetUserOption("Interface", "PlayByCloudClientReadyBehavior"), 
		function(option)
			Options.SetUserOption("Interface", "PlayByCloudClientReadyBehavior", option);
			Controls.ConfirmButton:SetDisabled(false);
		end
	);

	PopulateComboBox(Controls.ColorblindAdaptation, colorblindAdaptation_options, Options.GetAppOption("UI", "ColorblindAdaptation"), function(option)
		Options.SetAppOption("UI", "ColorblindAdaptation", option);
		Controls.ConfirmButton:SetDisabled(false);
		_PromptRestartGame = true;
    end);	

	if Controls.RGBControl ~= nil then	-- absent from the Aspyr macOS Options.xml
	PopulateComboBox(Controls.RGBControl, lightingRGB_options, Options.GetAppOption("UI", "UseRGBLighting"), function(option)
		Options.SetAppOption("UI", "UseRGBLighting", option);
		Controls.ConfirmButton:SetDisabled(false);
		_PromptRestartApp = true;
    end);	
	end

    -- we can't allow this to be changed in-game, too many things cache the values
    if IsInGame() then
        Controls.ColorblindAdaptation:SetDisabled(true);
    else
        Controls.ColorblindAdaptation:SetDisabled(false);
    end

	PopulateComboBox(Controls.StartInStrategicView, boolean_options, Options.GetUserOption("Gameplay", "StartInStrategicView"), function(option)
		Options.SetUserOption("Gameplay", "StartInStrategicView", option);
		Controls.ConfirmButton:SetDisabled(false);
		_PromptRestartGame = true;
	end);

    if Controls.MouseGrabPullDown ~= nil then	-- absent from the Aspyr macOS Options.xml
    PopulateComboBox(Controls.MouseGrabPullDown, grab_options, Options.GetAppOption("Video", "MouseGrab"), function(option)
		Options.SetAppOption("Video", "MouseGrab", option);
		Controls.ConfirmButton:SetDisabled(false);
        _PromptRestartApp = true;
	end);
    end

	PopulateComboBox(Controls.EdgeScrollPullDown, boolean_options, Options.GetUserOption("Gameplay", "EdgePan"), function(option)
		Options.SetUserOption("Gameplay", "EdgePan", option);
		Controls.ConfirmButton:SetDisabled(false);
        _PromptRestartApp = true;
	end, 
	UserConfiguration.IsValueLocked("EdgePan"));

	PopulateComboBox(Controls.AutoProdQueuePullDown, boolean_options, Options.GetUserOption("Gameplay", "AutoProdQueue"), function(option)
		Options.SetUserOption("Gameplay", "AutoProdQueue", option);
		Controls.ConfirmButton:SetDisabled(false);
	end, 
	UserConfiguration.IsValueLocked("AutoProdQueue"));

	PopulateComboBox(Controls.ReplaceDragWithClickPullDown, boolean_options, Options.GetUserOption("Interface", "ReplaceDragWithClick"), function(option)
		Options.SetUserOption("Interface", "ReplaceDragWithClick", option);
		Controls.ConfirmButton:SetDisabled(false);
		_PromptRestartApp = true;
	end, 
	UserConfiguration.IsValueLocked("ReplaceDragWithClick"));

	PopulateComboBox(Controls.UnitCyclingPullDown, boolean_options, Options.GetUserOption("Gameplay", "AutoUnitCycle"), function(option)
		Options.SetUserOption("Gameplay", "AutoUnitCycle", option);
		Controls.ConfirmButton:SetDisabled(false);
	end,
	UserConfiguration.IsValueLocked("AutoUnitCycle"));

	PopulateComboBox(Controls.RibbonStatsPullDown, ribbon_options, Options.GetUserOption("Interface", "RibbonStats"), function(option)
		Options.SetUserOption("Interface", "RibbonStats", option);
		Controls.ConfirmButton:SetDisabled(false);
	end,
	UserConfiguration.IsValueLocked("RibbonStats"));
	
	local chatTextSize  : number = Options.GetUserOption("Interface", "ChatTextValue") or MIN_CHAT_TEXT_SIZE;
	local chatSliderVal : number;
	if(chatTextSize == MAX_CHAT_TEXT_SIZE) then
		chatSliderVal = 1;
	end
	if(chatTextSize == 16) then
		chatSliderVal = .8;
	end
	if(chatTextSize == 14) then
		chatSliderVal = .4;
	end
	if(chatTextSize == MIN_CHAT_TEXT_SIZE) then
		chatSliderVal = 0;
	end
	Controls.ChatTextSizeSlider:SetValue(chatSliderVal);
	Controls.ChatTextValue:LocalizeAndSetText("LOC_OPTIONS_CHAT_TEXT_SIZE_VALUE", chatTextSize);
	Controls.ChatTextSizeSlider:RegisterSliderCallback(function(value)
		local adjustedValue : number;
		if(value == 1) then
			adjustedValue = MAX_CHAT_TEXT_SIZE;
		end
		if(value < 1) then
			adjustedValue = 16;
		end
		if(value < .5) then
			adjustedValue = 14;
		end
		if(value < .3) then
			adjustedValue = MIN_CHAT_TEXT_SIZE;
		end
		adjustedValue = math.clamp(adjustedValue, MIN_CHAT_TEXT_SIZE, MAX_CHAT_TEXT_SIZE);
		Options.SetUserOption("Interface", "ChatTextValue", adjustedValue);
		Controls.ConfirmButton:SetDisabled(false);
		Controls.ChatTextValue:LocalizeAndSetText("LOC_OPTIONS_CHAT_TEXT_SIZE_VALUE", adjustedValue);
	end);

	local minimapSize : number = Options.GetGraphicsOption("General", "MinimapSize") or 0.0;
	Controls.MinimapSizeSlider:SetValue(minimapSize);
	UI.SetMinimapSize(minimapSize);
	Controls.MinimapSizeSlider:RegisterSliderCallback(function(value)
		Options.SetGraphicsOption("General", "MinimapSize", value);
		Controls.ConfirmButton:SetDisabled(false);
		UI.SetMinimapSize(value);
	end);

	local plotTooltipDelay : number = Options.GetUserOption("Interface", "PlotTooltipDelay") or 0.2;
	Controls.PlotToolTipDelaySlider:SetValue(plotTooltipDelay / 2);
	Controls.PlotToolTipDelayValue:LocalizeAndSetText("LOC_OPTIONS_PLOT_TOOLTIP_DELAY_VALUE", plotTooltipDelay);
	Controls.PlotToolTipDelaySlider:RegisterSliderCallback(function(value)
		local adjustedValue : number = value * 2;
		Options.SetUserOption("Interface", "PlotTooltipDelay", adjustedValue);
		Controls.ConfirmButton:SetDisabled(false);
		Controls.PlotToolTipDelayValue:LocalizeAndSetText("LOC_OPTIONS_PLOT_TOOLTIP_DELAY_VALUE", adjustedValue);
	end);

	local scrollSpeed : number = Options.GetUserOption("Interface", "ScrollSpeed") or 1.0;
	if(scrollSpeed > MAX_SCROLL_SPEED or scrollSpeed < MIN_SCROLL_SPEED)then
		scrollSpeed = math.clamp(scrollSpeed, MIN_SCROLL_SPEED, (MAX_SCROLL_SPEED/2.0));
		Options.SetUserOption("Interface", "ScrollSpeed", scrollSpeed);
		Options.SaveOptions();
	end
	Controls.ScrollSpeedSlider:SetValue((scrollSpeed - MIN_SCROLL_SPEED) / MAX_SCROLL_SPEED);
	Controls.ScrollSpeedValue:LocalizeAndSetText("LOC_OPTIONS_SCROLL_SPEED_VALUE", scrollSpeed*100);	-- Show 0 to 100 instead of 0 to 1
	Controls.ScrollSpeedSlider:RegisterSliderCallback(function(value)
		local adjustedValue : number = MIN_SCROLL_SPEED + (MAX_SCROLL_SPEED * value);
		adjustedValue = math.clamp(adjustedValue, MIN_SCROLL_SPEED, MAX_SCROLL_SPEED);
		Options.SetUserOption("Interface", "ScrollSpeed", adjustedValue);
		Controls.ConfirmButton:SetDisabled(false);
		Controls.ScrollSpeedValue:LocalizeAndSetText("LOC_OPTIONS_SCROLL_SPEED_VALUE", adjustedValue*100);
	end);
	
	local scrollTextSpeed : number = Options.GetUserOption("Interface", "ScrollTextSpeed") or 1.0;
	Controls.ScrollTextSpeedSlider:SetValue((scrollTextSpeed - MIN_SCROLL_TEXT_SPEED) / MAX_SCROLL_TEXT_SPEED);
	Controls.ScrollTextSpeedValue:LocalizeAndSetText("LOC_OPTIONS_SCROLL_TEXT_SPEED_VALUE", scrollTextSpeed*100);
	Controls.ScrollTextSpeedSlider:RegisterSliderCallback(function(value)
		local adjustedValue : number = MIN_SCROLL_TEXT_SPEED + (MAX_SCROLL_SPEED * value);
		adjustedValue = math.clamp(adjustedValue, MIN_SCROLL_TEXT_SPEED, MAX_SCROLL_TEXT_SPEED);
		Options.SetUserOption("Interface", "ScrollTextSpeed", adjustedValue);
		Controls.ConfirmButton:SetDisabled(false);
		Controls.ScrollTextSpeedValue:LocalizeAndSetText("LOC_OPTIONS_SCROLL_TEXT_SPEED_VALUE", adjustedValue*100);
	end);

    -- Application
    PopulateComboBox(Controls.ShowIntroPullDown, boolean_options, Options.GetAppOption("Video", "PlayIntroVideo"), function(option)
        Options.SetAppOption("Video", "PlayIntroVideo", option);
		Controls.ConfirmButton:SetDisabled(false);
    end);

	PopulateCheckBox(Controls.WarnAboutModsCheckbox, Options.GetAppOption("UI", "WarnAboutModCompatibility"), function(option)
        Options.SetAppOption("UI", "WarnAboutModCompatibility", option);
		Controls.ConfirmButton:SetDisabled(false);
    end
    );


end

----------------------------------------------------------------        
-- Input handling
----------------------------------------------------------------       
function InputHandler( pInputStruct )
	-- Handle escape being pressed to cancel active key binding.
	local uiMsg = pInputStruct:GetMessageType();
	if(uiMsg == KeyEvents.KeyUp) then
		local uiKey = pInputStruct:GetKey();
		if(uiKey == Keys.VK_ESCAPE and not Controls.KeyBindingPopup:IsHidden()) then
			StopActiveKeyBinding();
			return true;
		end
        -- if we're here, we're not in control bindings mode
		if(uiKey == Keys.VK_ESCAPE) then
			OnCancel();
			return true;
		end
	end
	
	return false;
end

-------------------------------------------------------------------------------
-- 
-------------------------------------------------------------------------------
function InitializeKeyBinding()
		
	-- Key binding infrastructure.
	function RefreshKeyBinding()
		local ActionIdIndex = 1;
		local ActionNameIndex = 2;
		local ActionCategoryIndex = 3;
		local Gesture1Index = 4;
		local Gesture2Index = 5;

		local vanillaCategories = {
			["LOC_OPTIONS_HOTKEY_CATEGORY_UI"] = true,
			["LOC_OPTIONS_HOTKEY_CATEGORY_UNIT"] = true,
			["LOC_OPTIONS_HOTKEY_CATEGORY_GLOBAL"] = true,
			["LOC_OPTIONS_HOTKEY_CATEGORY_ONLINE"] = true,
			["LOC_OPTIONS_HOTKEY_CATEGORY_LENSES"] = true,
			["LOC_OPTIONS_HOTKEY_CATEGORY_UI_XP1"] = true,
			["LOC_OPTIONS_HOTKEY_CATEGORY_UI_XP2"] = true,
		};

		local actions = {};
		local count = Input.GetActionCount();
		for i = 0, count - 1, 1 do
			local action = Input.GetActionId(i);
			if(Input.ShouldShowActionKeybinding(action) and (not IsCAIActive() or not vanillaCategories[Input.GetActionCategory(action)])) then
				local info = {
					action,
					Locale.Lookup(Input.GetActionName(action)),
					Locale.Lookup(Input.GetActionCategory(action)),
					Input.GetGestureDisplayString(action, 0) or false,
					Input.GetGestureDisplayString(action, 1) or false
				};
				table.insert(actions, info);
			end
		end
	
		table.sort(actions, function(a, b)
			local result = Locale.Compare(a[ActionCategoryIndex], b[ActionCategoryIndex]);
			if(result == 0) then
				return Locale.Compare(a[ActionNameIndex], b[ActionNameIndex]) == -1;
			else
				return result == -1;
			end	
		end);


		_KeyBindingCategories:ResetInstances();
		_KeyBindingActions:ResetInstances();


		local currentCategory;
		for i, action in ipairs(actions) do
			if(currentCategory ~= action[ActionCategoryIndex]) then
				currentCategory = action[ActionCategoryIndex];
				local category = _KeyBindingCategories:GetInstance();
				category.CategoryName:SetText(currentCategory);
			end

			local entry = _KeyBindingActions:GetInstance();

			local actionId = action[ActionIdIndex];
			local binding = entry.Binding;
			entry.ActionName:SetText(action[ActionNameIndex]);
			binding:SetText(action[Gesture1Index] or "");
			binding:SetToolTipString(Locale.Lookup(Input.GetActionDescription(action[ActionIdIndex])) or "");
			binding:RegisterCallback(Mouse.eLClick, function()
				StartActiveKeyBinding(actionId, 0);
			end);
		
			local altBinding = entry.AltBinding;
			altBinding:SetText(action[Gesture2Index] or "");
			altBinding:SetToolTipString(Locale.Lookup(Input.GetActionDescription(action[ActionIdIndex])) or "");
			altBinding:RegisterCallback(Mouse.eLClick, function()
				StartActiveKeyBinding(actionId, 1);
			end);

		end

		Controls.KeyBindingsStack:CalculateSize();
		Controls.KeyBindingsScrollPanel:CalculateSize();
	end

	function StartActiveKeyBinding(actionId, index)
        Controls.BindingTitle:SetText(Locale.Lookup(Input.GetActionName(actionId)));
		Controls.KeyBindingPopup:SetHide(false);
		Controls.KeyBindingAlpha:SetToBeginning();
		Controls.KeyBindingAlpha:Play();
		Controls.KeyBindingSlide:SetToBeginning();
		Controls.KeyBindingSlide:Play();
		_CurrentAction = actionId;
		_CurrentActionIndex = index;
		Input.BeginRecordingGestures(true);
	end

	function StopActiveKeyBinding()
		_CurrentAction = nil
		_CurrentActionIndex = nil;
				
		Input.StopRecordingGestures();
		Input.ClearRecordedGestures();
		Controls.KeyBindingPopup:SetHide(true);
	end

	function BindRecordedGesture(gesture)
		if(_CurrentAction and _CurrentActionIndex) then
			Controls.ConfirmButton:SetDisabled(false);
			Input.BindAction(_CurrentAction, _CurrentActionIndex, gesture);
			RefreshKeyBinding();
		end

		StopActiveKeyBinding();
	end
	Events.InputGestureRecorded.Add(BindRecordedGesture);

	Controls.CancelBindingButton:RegisterCallback(Mouse.eLClick, function()
		StopActiveKeyBinding();
	end);

	Controls.ClearBindingButton:RegisterCallback(Mouse.eLClick, function()
		local currentAction = _CurrentAction;
		local currentActionIndex = _CurrentActionIndex;

		StopActiveKeyBinding();	

		if(currentAction and currentActionIndex) then
            Controls.ConfirmButton:SetDisabled(false);
			Input.ClearGesture(currentAction, currentActionIndex);
			RefreshKeyBinding();
		end		
	end);

	-- Initialize buttons and categories
	RefreshKeyBinding();
	Controls.KeyBindingsScrollPanel:SetScrollValue(0);
end

-------------------------------------------------------------------------------
function OnShow()
	RefreshKeyBinding();
	UserConfiguration.SaveCheckpoint();
    PopulateGraphicsOptions();
    TemporaryHardCodedGoodness();

	-- Disable confirm button until user changes any option
	Controls.ConfirmButton:SetDisabled(true);

	if IsInGame() and GameConfiguration.IsAnyMultiplayer() then
		m_pendingGameConfigChanges = {};
		g_BroadcastNetworkConfigOnSave = false;
		BuildGameSetup(Options_UI_CreateParameter);
		Controls.GameSetupContainer:SetHide(false);
	else
		Controls.GameSetupContainer:SetHide(true);
	end
end

-------------------------------------------------------------------------------
function BroadcastGameConfigChanges() end -- Do nothing, we broadcast changes inside OnConfirm

-------------------------------------------------------------------------------
function Options_UI_CreateParameter(o, parameter)
	-- Add the colon to the setting name to match convention of options screen
	parameter.Name = parameter.Name .. ":";
	GameParameters_UI_CreateParameter(o, parameter);
end

-------------------------------------------------------------------------------
BASE_Config_Read = SetupParameters.Config_Read;
function SetupParameters:Config_Read(group, id)
	
	if m_pendingGameConfigChanges[group] and m_pendingGameConfigChanges[group][id] then
		return m_pendingGameConfigChanges[group][id];
	end

	return BASE_Config_Read(self, group, id);
end

-------------------------------------------------------------------------------
BASE_Config_Write = SetupParameters.Config_Write;
function SetupParameters:Config_Write(group, id, value)
	local prevValue = self:Config_Read(group, id);
	if prevValue ~= value then
		Controls.ConfirmButton:SetDisabled(false);

		if not m_pendingGameConfigChanges[group] then
			m_pendingGameConfigChanges[group] = {};
		end
		
		m_pendingGameConfigChanges[group][id] = value;
		return true;
	end
	return false;
end

-------------------------------------------------------------------------------
function OnToggleAdvancedOptions()
	if(Controls.AdvancedGraphicsOptions:IsSelected()) then
		Controls.AdvancedGraphicsOptions:SetSelected(false);
		Controls.AdvancedGraphicsOptions:SetText(Locale.Lookup("LOC_OPTIONS_SHOW_ADVANCED_GRAPHICS"));
		Controls.AdvancedOptionsContainer:SetHide(true);
	else
		Controls.AdvancedGraphicsOptions:SetSelected(true);
		Controls.AdvancedGraphicsOptions:SetText(Locale.Lookup("LOC_OPTIONS_HIDE_ADVANCED_GRAPHICS"));
		Controls.AdvancedOptionsContainer:SetHide(false);
	end
	Controls.GraphicsOptionsStack:CalculateSize();	
	Controls.GraphicsOptionsPanel:CalculateSize();
end
-------------------------------------------------------------------------------
function OnSwitchUILayout()
	LuaEvents.SwitchLayoutPopup_OpenSwitchLayoutPopup();
end
-------------------------------------------------------------------------------
function Resize()
	local screenX, screenY:number = UIManager:GetScreenSizeVal();
	if(screenY >= MIN_SCREEN_Y + (Controls.LogoContainer:GetSizeY()+ Controls.LogoContainer:GetOffsetY() * 2)) then
		Controls.MainWindow:SetSizeY(screenY-(Controls.LogoContainer:GetSizeY() + Controls.LogoContainer:GetOffsetY() * 2));
		Controls.Content:SetSizeY(SCREEN_OFFSET_Y + Controls.MainWindow:GetSizeY()-(Controls.ConfirmButton:GetSizeY() + Controls.LogoContainer:GetSizeY()));
	else
		Controls.MainWindow:SetSizeY(screenY);
		Controls.Content:SetSizeY(MIN_SCREEN_OFFSET_Y + Controls.MainWindow:GetSizeY()-(Controls.ConfirmButton:GetSizeY()));
	end
end

function OnUpdateUI( type:number, tag:string, iData1:number, iData2:number, strData1:string )   
  if type == SystemUpdateUI.ScreenResize then
    Resize();
  end
end

function OnUpdateGraphicsOptions()
    PopulateGraphicsOptions();  -- Ensure that the new monitor's resolutions are shown in the UI
end

-- ===========================================================================
--	UICallback
--	tab, a data struct of a tab OR an index of the struct to use
-- ===========================================================================
function OnSelectTab( tab )
	
	-- If an index, use to look up tab structure
	if type(tab)=="number" then
		originalTabValue = tab; -- save for error message
		tab = m_tabs[tab];
		if tab == nil then
			UI.DataError("Could not switch option tab, invalid tab id passed in: "..tostring(originalTabValue));
			return;
		end
	end

	local button = tab[1];
	local panel = tab[2];
	local title = tab[3]
	for i, v in ipairs(m_tabs) do
		v[2]:SetHide(true);
		v[1]:SetSelected(false);
		if tab[4] == 1 then
			Controls.ResetButton:SetHide(true);
		else
			Controls.ResetButton:SetHide(false);
		end
	end	
	button:SetSelected(true);
	panel:SetHide(false);		
	Controls.WindowTitle:SetText(Locale.ToUpper(Locale.Lookup(title)));
end

function Initialize()

	_PromptRestartApp = false;
	_PromptRestartGame = false;
	_PromptResolutionAck = false;

	_kPopupDialog = PopupDialog:new( "Options" );

	Controls.AdvancedGraphicsOptions:RegisterCallback(Mouse.eLClick, OnToggleAdvancedOptions);
	Controls.AdvancedGraphicsOptions:RegisterCallback( Mouse.eMouseEnter, function() UI.PlaySound("Main_Menu_Mouse_Over"); end);

	Controls.WindowCloseButton:RegisterCallback(Mouse.eLClick, OnCancel);
	Controls.WindowCloseButton:RegisterCallback( Mouse.eMouseEnter, function() UI.PlaySound("Main_Menu_Mouse_Over"); end);

	Controls.SwitchUILayout:RegisterCallback(Mouse.eLClick, OnSwitchUILayout);
	Controls.SwitchUILayout:RegisterCallback( Mouse.eMouseEnter, function() UI.PlaySound("Main_Menu_Mouse_Over"); end);

	Controls.ResetButton:RegisterCallback(Mouse.eLClick, OnReset);
	Controls.ResetButton:RegisterCallback( Mouse.eMouseEnter, function() UI.PlaySound("Main_Menu_Mouse_Over"); end);

	Controls.ConfirmButton:RegisterCallback(Mouse.eLClick, OnConfirm);
	Controls.ConfirmButton:RegisterCallback( Mouse.eMouseEnter, function() UI.PlaySound("Main_Menu_Mouse_Over"); end);

	
	Controls.CancelBindingButton:RegisterCallback( Mouse.eMouseEnter, function() UI.PlaySound("Main_Menu_Mouse_Over"); end);
	Controls.ClearBindingButton:RegisterCallback( Mouse.eMouseEnter, function() UI.PlaySound("Main_Menu_Mouse_Over"); end);
	
	Events.OptionChangeRequiresAppRestart.Add(OnOptionChangeRequiresAppRestart);
	Events.OptionChangeRequiresGameRestart.Add(OnOptionChangeRequiresGameRestart);
	Events.OptionChangeRequiresResolutionAck.Add(OnOptionChangeRequiresResolutionAck);

	LuaEvents.PBCNotifyRemind_ShowOptions.Add(OnPBCNotifyRemind_ShowOptions);

	ContextPtr:SetShowHandler( OnShow );
	ContextPtr:SetInputHandler(InputHandler, true );

	--AutoSizeGridButton(Controls.AdvancedGraphicsOptions,250,22,10,"H");
	AutoSizeGridButton(Controls.WindowCloseButton,133,36);
	Controls.GraphicsOptionsPanel:CalculateSize();

	m_tabs = {
		{Controls.GameTab,		Controls.GameOptions,				"LOC_OPTIONS_GAME_OPTIONS",         0},
		{Controls.GraphicsTab,	Controls.GraphicsOptions,			"LOC_OPTIONS_GRAPHICS_OPTIONS",     0},
		{Controls.AudioTab,		Controls.AudioOptions,				"LOC_OPTIONS_AUDIO_OPTIONS",        0},
		{Controls.InterfaceTab, Controls.InterfaceOptions,			"LOC_OPTIONS_INTERFACE_OPTIONS",    0},
		{Controls.AppTab,		Controls.ApplicationOptions,		"LOC_OPTIONS_APPLICATION_OPTIONS",  0},
	};

	-- TODO: Some platforms set language outside of the application at which point we must disable this panel.
	local supportsChangingLanguage = true;

	if(supportsChangingLanguage) then
		table.insert(m_tabs, {Controls.LanguageTab, Controls.LanguageOptions,"LOC_OPTIONS_LANGUAGE_OPTIONS",0});
	end

	-- TODO: Some platforms don't allow for key binding.  Disable this panel.
	local supportsKeyBinding = true;

	if(supportsKeyBinding) then
		table.insert(m_tabs, {Controls.KeyBindingsTab, Controls.KeyBindings,"LOC_OPTIONS_KEY_BINDINGS_OPTIONS",1});
		InitializeKeyBinding();
	end
	
	for i, tab in ipairs(m_tabs) do
		local button = tab[1];
		button:RegisterCallback(Mouse.eMouseEnter, function()
            UI.PlaySound("Main_Menu_Mouse_Over");
		end);
		button:RegisterCallback(Mouse.eLClick, function() OnSelectTab(tab); end );
		button:SetHide(false);
	end

	if (Network.GetNetworkPlatform() == NetworkPlatform.NETWORK_PLATFORM_EOS) then
		Controls.SteamControllerMessage:SetHide(true);
	end

	m_tabs[1][1]:SetSelected(true);
	Controls.WindowTitle:SetText(Locale.ToUpper(Locale.Lookup(m_tabs[1][3])));
	Controls.TabStack:CalculateSize();

	Events.SystemUpdateUI.Add( OnUpdateUI );
    Events.UpdateGraphicsOptions.Add( OnUpdateGraphicsOptions );

	Resize();
end

--#Accessibility integration
-- ===========================================================================
-- All accessibility hooks live in this section. The screen's vanilla code
-- above is unchanged; everything here wraps it or builds parallel widgets
-- through the new CAI UI manager (see docs/ui-manager.md).
--
-- Layout: Panel root
--   ├── TabControl (Game / Graphics / Audio / Interface / Application /
--   │              Language? / KeyBindings?)
--   └── Action row (Confirm, Reset, Cancel)
--
-- The screen mirrors vanilla state: each widget reads live from the matching
-- Controls.* control and writes back through the vanilla setter handler that
-- PopulateComboBox/PopulateCheckBox/PopulateEditBox registered. The CAI tree
-- on the keybindings page rebuilds whenever vanilla's RefreshKeyBinding runs.
-- ===========================================================================
include("caiUtils")

local mgr             = CAI:GetUIManager()
local optionsRoot     ---@type UIWidget|nil
local tabs            ---@type UIWidget|nil
local keysTree        ---@type UIWidget|nil
local rootPushed      = false
local m_tabPages      = {} ---@type table<integer, UIWidget>     -- vanilla tab idx -> TabPage
local m_ctrlData      = {} ---@type table<table, table>          -- vanilla ctrl -> { values?, handler? }
local m_resModes      = {} ---@type table[]                       -- list of { label, w, h, hz }
local m_suppressTabSync = false  -- guard against vanilla/CAI tab-switch ping-pong
local m_caiDeferredUpdate ---@type fun()|nil

local function CAI_OnUpdate()
    if m_caiDeferredUpdate then
        local fn = m_caiDeferredUpdate
        m_caiDeferredUpdate = nil
        fn()
    end
end

-- ---------------------------------------------------------------------------
-- Capture vanilla populate handlers so each widget can read its handler back
-- ---------------------------------------------------------------------------

PopulateComboBox = WrapFunc(PopulateComboBox, function(orig, ctrl, vals, sel, handler, locked)
    orig(ctrl, vals, sel, handler, locked)
    m_ctrlData[ctrl] = { values = vals, selected = sel, handler = handler }
end)

PopulateCheckBox = WrapFunc(PopulateCheckBox, function(orig, ctrl, val, handler, locked)
    orig(ctrl, val, handler, locked)
    m_ctrlData[ctrl] = { handler = handler }
end)

PopulateEditBox = WrapFunc(PopulateEditBox, function(orig, ctrl, val, handler, locked)
    orig(ctrl, val, handler, locked)
    m_ctrlData[ctrl] = { handler = handler }
end)

AdjustResolutionPulldown = WrapFunc(AdjustResolutionPulldown, function(orig, window_mode, is_in_game)
    orig(window_mode, is_in_game)
    m_resModes = {}
    for _, v in ipairs(Options.GetAvailableDisplayModes()) do
        local lbl = v.Width .. "x" .. v.Height
        if window_mode == FULLSCREEN_OPTION then lbl = lbl .. " (" .. v.RefreshRate .. " Hz)" end
        table.insert(m_resModes, { label = lbl, w = v.Width, h = v.Height, hz = v.RefreshRate })
    end
end)

-- ---------------------------------------------------------------------------
-- Keybindings tree
-- ---------------------------------------------------------------------------

local function GestureOrUnbound(actionId, slot)
    local g = GetGestureDisplayText(actionId, slot)
    if not g or g == "" then return Locale.Lookup("LOC_CAI_KEYBINDS_UNBOUND") end
    return g
end

local bindingCaptureWidget    ---@type UIWidget|nil
local bindingCaptureListener  ---@type fun()|nil
local bindingActionId         ---@type any|nil

---Close the capture widget if pushed and detach the one-shot gesture listener.
local function CloseBindingCapture()
    if bindingCaptureListener then
        Events.InputGestureRecorded.Remove(bindingCaptureListener)
        bindingCaptureListener = nil
    end
    if bindingCaptureWidget then
        mgr:RemoveFromStack(bindingCaptureWidget:GetId())
        bindingCaptureWidget = nil
    end
end

---Push a "press a key" announcement and start vanilla gesture recording.
---The capture widget owns Escape (cancels + pops) and a one-shot
---InputGestureRecorded listener pops it after vanilla's BindRecordedGesture
---has applied the new binding.
local function OpenBindingCapture(actionId, slot)
    if bindingCaptureWidget then return end
    bindingActionId = actionId
    local actionName = Locale.Lookup(Input.GetActionName(actionId))
    bindingCaptureWidget = mgr:CreateWidget(mgr:GenerateWidgetId("CAIKeys_Capture"), "StaticText", {
        Label = function() return Locale.Lookup("LOC_CAI_KEYBINDING_PRESS_KEY", actionName) end,
    })
    bindingCaptureWidget:AddInputBindings({
        {
            Key = Keys.VK_ESCAPE, MSG = KeyEvents.KeyUp,
            Description = "LOC_CAI_KB_CANCEL_BINDING",
            Action = function()
                StopActiveKeyBinding()
                CloseBindingCapture()
                return true
            end,
        },
    })
    -- Register the one-shot listener BEFORE BeginRecordingGestures so we
    -- don't miss a fast recording. Vanilla's BindRecordedGesture is added in
    -- InitializeKeyBinding earlier, so it fires first and applies the bind;
    -- our listener then tears down the CAI capture widget.
    bindingCaptureListener = function() CloseBindingCapture() end
    Events.InputGestureRecorded.Add(bindingCaptureListener)
    bindingCaptureWidget:On("dismiss", function() StopActiveKeyBinding(); CloseBindingCapture() end)
    mgr:Push(bindingCaptureWidget, { priority = PopupPriority.Current })
    -- Defer BeginRecordingGestures by one frame so the activating Enter is
    -- fully drained from the input queue before the recorder turns on —
    -- otherwise it captures the same Enter and immediately binds VK_RETURN.
    m_caiDeferredUpdate = function()
        StartActiveKeyBinding(actionId, slot)
    end
end

local function HandleKeybindAction(actionId, actionName, value)
    if value == "p" then
        OpenBindingCapture(actionId, 0)
    elseif value == "s" then
        OpenBindingCapture(actionId, 1)
    elseif value == "c" then
        Input.ClearGesture(actionId, 0)
        Input.ClearGesture(actionId, 1)
        Controls.ConfirmButton:SetDisabled(false)
        Speak(Locale.Lookup("LOC_CAI_KEYBINDS_CLEARED", actionName), true)
        RefreshKeyBinding()
    end
end

local function RebuildKeyBindingsTree()
    if not keysTree then return end
    local targetKey
    if bindingActionId then
        targetKey = "act:" .. tostring(bindingActionId)
    else
        local capture = mgr:CaptureFocusKey(keysTree)
        targetKey = capture and capture.key or nil
    end
    bindingActionId = nil
    keysTree:ClearChildren()

    local vanillaCategories = {
        ["LOC_OPTIONS_HOTKEY_CATEGORY_UI"] = true,
        ["LOC_OPTIONS_HOTKEY_CATEGORY_UNIT"] = true,
        ["LOC_OPTIONS_HOTKEY_CATEGORY_GLOBAL"] = true,
        ["LOC_OPTIONS_HOTKEY_CATEGORY_ONLINE"] = true,
        ["LOC_OPTIONS_HOTKEY_CATEGORY_LENSES"] = true,
        ["LOC_OPTIONS_HOTKEY_CATEGORY_UI_XP1"] = true,
        ["LOC_OPTIONS_HOTKEY_CATEGORY_UI_XP2"] = true,
    }

    local actions = {}
    local count = Input.GetActionCount()
    for i = 0, count - 1 do
        local action = Input.GetActionId(i)
        if Input.ShouldShowActionKeybinding(action) and (not IsCAIActive() or not vanillaCategories[Input.GetActionCategory(action)]) then
            table.insert(actions, {
                id       = action,
                name     = Locale.Lookup(Input.GetActionName(action)),
                category = Locale.Lookup(Input.GetActionCategory(action)),
            })
        end
    end
    table.sort(actions, function(a, b)
        local r = Locale.Compare(a.category, b.category)
        if r == 0 then return Locale.Compare(a.name, b.name) == -1 end
        return r == -1
    end)

    local catNode, catKey
    for _, info in ipairs(actions) do
        local actionId   = info.id
        local actionName = info.name
        if info.category ~= catKey then
            catKey = info.category
            catNode = mgr:CreateWidget(mgr:GenerateWidgetId("CAIKeys_Cat"), "TreeItem", {
                Label    = info.category,
                FocusKey = "cat:" .. info.category,
            })
            keysTree:AddChild(catNode)
        end

        local actionNode = mgr:CreateWidget(mgr:GenerateWidgetId("CAIKeys_Act"), "Dropdown", {
            Label    = function()
                return Locale.Lookup("LOC_CAI_KEYBINDS_ACTION_LINE",
                    actionName,
                    GestureOrUnbound(actionId, 0),
                    GestureOrUnbound(actionId, 1))
            end,
            Tooltip  = function() return Locale.Lookup(Input.GetActionDescription(actionId)) or "" end,
            FocusKey = "act:" .. tostring(actionId),
        })
        actionNode:SetOptions({
            { label = Locale.Lookup("LOC_CAI_KEYBINDS_SET_PRIMARY"),   value = "p" },
            { label = Locale.Lookup("LOC_CAI_KEYBINDS_SET_SECONDARY"), value = "s" },
            { label = Locale.Lookup("LOC_CAI_KEYBINDS_CLEAR"),         value = "c" },
        })
        actionNode:On("value_changed", function(_, v)
            actionNode._selectedIndex = 0
            HandleKeybindAction(actionId, actionName, v)
        end)
        catNode:AddChild(actionNode)
    end

    mgr:PrepareFocus(keysTree, targetKey)
end

-- ---------------------------------------------------------------------------
-- Reset key bindings to default
-- ---------------------------------------------------------------------------

local keysResetDialog ---@type UIWidget|nil

local function CloseKeysResetDialog()
    if keysResetDialog then
        mgr:RemoveFromStack(keysResetDialog:GetId())
        keysResetDialog = nil
    end
end

---Confirm dialog for resetting every key binding to its default. Because the
---game only reads InputSettings.json at startup, deleting it takes effect on
---the next launch; the dialog states that a game restart is required. OK routes
---to the mod DLL's ResetInputBindings, which removes the file.
local function OpenKeysResetDialog()
    CloseKeysResetDialog()

    local okBtn = mgr:CreateWidget(mgr:GenerateWidgetId("CAIKeys_ResetOK"), "Button", {
        Label = function() return Locale.Lookup("LOC_OK_BUTTON") end,
    })
    okBtn:On("activate", function()
        CloseKeysResetDialog()
        if CAI.ResetInputBindings() then
            Speak(Locale.Lookup("LOC_CAI_KEYBINDS_RESET_DONE"))
        else
            Speak(Locale.Lookup("LOC_CAI_KEYBINDS_RESET_FAILED"))
        end
    end)

    local cancelBtn = mgr:CreateWidget(mgr:GenerateWidgetId("CAIKeys_ResetCancel"), "Button", {
        Label = function() return Locale.Lookup("LOC_CANCEL_BUTTON") end,
    })
    cancelBtn:On("activate", CloseKeysResetDialog)

    local body = mgr:CreateWidget(mgr:GenerateWidgetId("CAIKeys_ResetBody"), "StaticText", {
        Label = function() return Locale.Lookup("LOC_CAI_KEYBINDS_RESET_CONFIRM") end,
    })

    -- Default to Cancel: this discards all custom bindings and cannot be undone.
    keysResetDialog = mgr.WidgetHelpers.MakeGeneralDialog(
        function() return Locale.Lookup("LOC_CAI_KEYBINDS_RESET_DEFAULT") end,
        { okBtn, cancelBtn },
        { body },
        2
    )
    if keysResetDialog then
        keysResetDialog:AddInputBindings({
            {
                Key = Keys.VK_ESCAPE,
                MSG = KeyEvents.KeyUp,
                Description = "LOC_CAI_KB_CLOSE",
                Action = function()
                    CloseKeysResetDialog()
                    return true
                end,
            },
        })
        mgr:Push(keysResetDialog)
    end
end

-- ---------------------------------------------------------------------------
-- Widget factories
-- ---------------------------------------------------------------------------

---Build option list [{label, value}] from m_ctrlData entry
local function BuildDropdownOptions(values)
    local out = {}
    for i, opt in ipairs(values) do
        local label = type(opt[1]) == "string" and Locale.Lookup(opt[1]) or tostring(opt[1])
        out[i] = { label = label, value = opt[2] }
    end
    return out
end

---Index whose label matches the current vanilla button text (best-effort).
---Returns 1 if no match.
local function SelectedIndexFor(options, currentText)
    if not currentText then return 1 end
    for i, opt in ipairs(options) do
        if opt.label == currentText then return i end
    end
    return 1
end

---Standard dropdown backed by a PopulateComboBox-registered control.
local function W_Dropdown(labelText, ctrl)
    local data = m_ctrlData[ctrl]
    if not (data and data.values) then return nil end
    local options = BuildDropdownOptions(data.values)
    local w = mgr:CreateWidget(mgr:GenerateWidgetId("CAIOpt_Dropdown"), "Dropdown", {
        Label             = function() return labelText end,
        Tooltip           = function() return ctrl:GetToolTipString() or "" end,
        DisabledPredicate = function() return ctrl:IsDisabled() end,
        HiddenPredicate   = function() return ctrl:IsHidden() end,
    })
    w:SetFocusSound("Main_Menu_Mouse_Over")
    w:SetOptions(options)
    w:SetSelectedIndex(SelectedIndexFor(options, ctrl:GetButton() and ctrl:GetButton():GetText() or nil), true)
    w:SetValueSetter(function(_, value)
        if data.handler then data.handler(value) end
        -- Mirror the vanilla button text so the visual control matches the
        -- CAI selection (PopulateComboBox's RegisterSelectionCallback does
        -- this when the user clicks the native pulldown; we bypass that).
        for _, opt in ipairs(data.values) do
            if opt[2] == value and ctrl:GetButton() then
                ctrl:GetButton():LocalizeAndSetText(opt[1])
                break
            end
        end
    end)
    return w
end

---Checkbox backed by a PopulateCheckBox-registered control.
local function W_Checkbox(ctrl)
    local data = m_ctrlData[ctrl]
    if not data then return nil end
    local w = mgr:CreateWidget(mgr:GenerateWidgetId("CAIOpt_Checkbox"), "Checkbox", {
        Label             = function() return ctrl:GetText() or "" end,
        Tooltip           = function() return ctrl:GetToolTipString() or "" end,
        DisabledPredicate = function() return ctrl:IsDisabled() end,
        HiddenPredicate   = function() return ctrl:IsHidden() end,
    })
    w:SetFocusSound("Main_Menu_Mouse_Over")
    w:SetChecked(ctrl:IsSelected(), true)
    w:SetValueSetter(function(_, checked)
        if ctrl:IsSelected() ~= checked then
            ctrl:DoLeftClick()
        end
    end)
    return w
end

---Return the enabled and disabled values when a vanilla pulldown contains
---exactly those two choices, regardless of their order.
local function GetBooleanDropdownValues(values)
    if not values or #values ~= 2 then return nil, nil end
    local enabledValue, disabledValue
    for _, opt in ipairs(values) do
        if opt[1] == "LOC_OPTIONS_ENABLED" then
            enabledValue = opt[2]
        elseif opt[1] == "LOC_OPTIONS_DISABLED" then
            disabledValue = opt[2]
        else
            return nil, nil
        end
    end
    return enabledValue, disabledValue
end

---Checkbox backed by a PopulateComboBox-registered Enabled/Disabled control.
local function W_BooleanDropdown(labelText, ctrl, data, enabledValue, disabledValue)
    local w = mgr:CreateWidget(mgr:GenerateWidgetId("CAIOpt_Checkbox"), "Checkbox", {
        Label             = function() return labelText end,
        Tooltip           = function() return ctrl:GetToolTipString() or "" end,
        DisabledPredicate = function() return ctrl:IsDisabled() end,
        HiddenPredicate   = function() return ctrl:IsHidden() end,
    })
    w:SetFocusSound("Main_Menu_Mouse_Over")
    w:SetChecked(data.selected == enabledValue, true)
    w:SetValueSetter(function(_, checked)
        local value = checked and enabledValue or disabledValue
        if data.handler then data.handler(value) end
        if ctrl:GetButton() then
            ctrl:GetButton():LocalizeAndSetText(checked and "LOC_OPTIONS_ENABLED" or "LOC_OPTIONS_DISABLED")
        end
        data.selected = value
    end)
    return w
end

---Edit box backed by a PopulateEditBox-registered control.
local function W_EditBox(labelText, ctrl)
    local data = m_ctrlData[ctrl]
    if not data then return nil end
    local w = mgr:CreateWidget(mgr:GenerateWidgetId("CAIOpt_Edit"), "EditBox", {
        Label             = function() return labelText end,
        Tooltip           = function() return ctrl:GetToolTipString() or "" end,
        DisabledPredicate = function() return ctrl:IsDisabled() end,
        HiddenPredicate   = function() return ctrl:IsHidden() end,
    })
    w:SetFocusSound("Main_Menu_Mouse_Over")
    w:SetText(ctrl:GetText() or "", true)
    w:SetValueSetter(function(_, text)
        ctrl:SetText(text)
        if data.handler then data.handler(text) end
        Controls.ConfirmButton:SetDisabled(false)
    end)
    return w
end

---Stepped slider: vanilla SetStepAndCall drives all the side-effects.
local function W_SteppedSlider(labelText, sliderCtrl, valueLabelCtrl)
    local numSteps = sliderCtrl:GetNumSteps() or 0
    local w = mgr:CreateWidget(mgr:GenerateWidgetId("CAIOpt_Slider"), "Slider", {
        Label             = function() return labelText end,
        Tooltip           = function() return sliderCtrl:GetToolTipString() or "" end,
        DisabledPredicate = function() return sliderCtrl:IsDisabled() end,
        HiddenPredicate   = function() return sliderCtrl:IsHidden() end,
    })
    w:SetFocusSound("Main_Menu_Mouse_Over")
    w:SetMin(0); w:SetMax(numSteps); w:SetStepSize(1); w:SetPageStep(math.max(1, math.floor(numSteps / 10)))
    -- ValueGetter reads the vanilla value-label control when present so we
    -- announce the same "1080p" / "5%" / etc. string the user sees.
    w:SetValueGetter(function()
        if valueLabelCtrl and valueLabelCtrl.GetText then return valueLabelCtrl:GetText() or "" end
        return tostring(sliderCtrl:GetStep() or 0)
    end)
    w:SetValue(sliderCtrl:GetStep() or 0, true)
    w:SetValueSetter(function(_, step)
        sliderCtrl:SetStepAndCall(step)
        Controls.ConfirmButton:SetDisabled(false)
    end)
    return w
end

---Continuous audio-volume slider. Vanilla SetAudioOption writes the change;
---we also update the slider control so the visual stays in sync.
local function W_VolSlider(labelText, sliderCtrl, audioGroup, audioKey, soundKey)
    local w = mgr:CreateWidget(mgr:GenerateWidgetId("CAIOpt_VolSlider"), "Slider", {
        Label             = function() return labelText end,
        Tooltip           = function() return sliderCtrl:GetToolTipString() or "" end,
        DisabledPredicate = function() return sliderCtrl:IsDisabled() end,
        HiddenPredicate   = function() return sliderCtrl:IsHidden() end,
    })
    w:SetFocusSound("Main_Menu_Mouse_Over")
    -- Vanilla audio sliders are normalized continuous controls in the native
    -- UI (`SetValue(value / 100.0)` / callback `value * 100.0`), so keep the
    -- CAI widget on the same 0..1 range instead of quantizing to integer
    -- percent steps.
    w:SetMin(0.0); w:SetMax(1.0); w:SetStepSize(0.01); w:SetPageStep(0.1)
    w:SetValueGetter(function()
        return tostring(math.floor(((sliderCtrl:GetValue() or 0) * 100) + 0.5)) .. "%"
    end)
    w:SetValue(sliderCtrl:GetValue() or 0, true)
    w:SetValueSetter(function(_, v)
        v = math.max(0.0, math.min(v, 1.0))
        sliderCtrl:SetValue(v)
        Options.SetAudioOption(audioGroup, audioKey, v * 100.0, 0)
        if soundKey then UI.PlaySound(soundKey) end
        Controls.ConfirmButton:SetDisabled(false)
    end)
    return w
end

---Generic continuous slider that writes to a user/graphics option via setter.
---The setter receives the [0..1] normalized slider value AND the live vanilla
---value control after writing, so labels stay in sync.
---@param labelText string
---@param sliderCtrl table
---@param valueLabelCtrl table|nil
---@param setterFn fun(v:number) -- called with normalized [0..1]
local function W_ContSlider(labelText, sliderCtrl, valueLabelCtrl, setterFn)
    local w = mgr:CreateWidget(mgr:GenerateWidgetId("CAIOpt_ContSlider"), "Slider", {
        Label             = function() return labelText end,
        Tooltip           = function() return sliderCtrl:GetToolTipString() or "" end,
        DisabledPredicate = function() return sliderCtrl:IsDisabled() end,
        HiddenPredicate   = function() return sliderCtrl:IsHidden() end,
    })
    w:SetFocusSound("Main_Menu_Mouse_Over")
    w:SetMin(0); w:SetMax(100); w:SetStepSize(1); w:SetPageStep(10)
    w:SetValueGetter(function()
        if valueLabelCtrl and valueLabelCtrl.GetText then return valueLabelCtrl:GetText() or "" end
        return tostring(math.floor((sliderCtrl:GetValue() or 0) * 100)) .. "%"
    end)
    w:SetValue(math.floor((sliderCtrl:GetValue() or 0) * 100), true)
    w:SetValueSetter(function(_, pct)
        local v = math.max(0.0, math.min(pct / 100.0, 1.0))
        sliderCtrl:SetValue(v)
        setterFn(v)
        Controls.ConfirmButton:SetDisabled(false)
    end)
    return w
end

---Simple button bound to a vanilla control's text + callback.
local function W_Button(ctrl, onActivate)
    local w = mgr:CreateWidget(mgr:GenerateWidgetId("CAIOpt_Button"), "Button", {
        Label             = function() return ctrl:GetText() or "" end,
        Tooltip           = function() return ctrl:GetToolTipString() or "" end,
        DisabledPredicate = function() return ctrl:IsDisabled() end,
        HiddenPredicate   = function() return ctrl:IsHidden() end,
    })
    w:SetFocusSound("Main_Menu_Mouse_Over")
    w:On("activate", onActivate)
    return w
end

---Custom-list dropdown: options are not from PopulateComboBox but built by
---the caller. `optionsFn` returns the option list at build time, `onCommit`
---runs with the selected option's value.
local function W_CustomDropdown(labelText, ctrl, optionsFn, onCommit)
    local w = mgr:CreateWidget(mgr:GenerateWidgetId("CAIOpt_Dropdown"), "Dropdown", {
        Label             = function() return labelText end,
        Tooltip           = function() return ctrl:GetToolTipString() or "" end,
        DisabledPredicate = function() return ctrl:IsDisabled() end,
        HiddenPredicate   = function() return ctrl:IsHidden() end,
    })
    w:SetFocusSound("Main_Menu_Mouse_Over")
    local options = optionsFn() or {}
    w:SetOptions(options)
    local currentText = ctrl:GetButton() and ctrl:GetButton():GetText() or nil
    w:SetSelectedIndex(SelectedIndexFor(options, currentText), true)
    w:SetValueSetter(function(_, value) onCommit(value) end)
    return w
end

-- ---------------------------------------------------------------------------
-- Spec dispatch
-- ---------------------------------------------------------------------------

---Dispatch one spec entry to the matching factory. s.adv=true overrides
---HiddenPredicate to track the AdvancedOptionsContainer so navigation skips
---when the advanced section is collapsed.
local function BuildFromSpec(s)
    if s.when and not s.when() then return nil end
    local lbl = s.label and Locale.Lookup(s.label) or (s.labelFn and s.labelFn()) or nil
    local w
    if s.type == "D" then
        local data = m_ctrlData[s.ctrl]
        local enabledValue, disabledValue = GetBooleanDropdownValues(data and data.values)
        if enabledValue ~= nil and disabledValue ~= nil then
            w = W_BooleanDropdown(lbl, s.ctrl, data, enabledValue, disabledValue)
        else
            w = W_Dropdown(lbl, s.ctrl)
        end
    elseif s.type == "C" then
        w = W_Checkbox(s.ctrl)
    elseif s.type == "E" then
        w = W_EditBox(lbl, s.ctrl)
    elseif s.type == "S" then
        w = W_SteppedSlider(lbl, s.ctrl, s.val)
    elseif s.type == "V" then
        w = W_VolSlider(lbl, s.ctrl, s.grp, s.key, s.snd)
    elseif s.type == "X" then
        w = s.build()
    end
    if w and s.adv then
        w:SetHiddenPredicate(function() return Controls.AdvancedOptionsContainer:IsHidden() end)
    end
    return w
end

local function AddSpecsTo(pageList, specs)
    for _, s in ipairs(specs) do
        local w = BuildFromSpec(s)
        if w then pageList:AddChild(w) end
    end
end

-- ---------------------------------------------------------------------------
-- Per-tab specs
-- ---------------------------------------------------------------------------

local gameTabSpecs = {
    { type = "D", label = "LOC_OPTIONS_QUICK_COMBAT",  ctrl = Controls.QuickCombatPullDown },
    { type = "D", label = "LOC_OPTIONS_QUICK_MOVEMENT", ctrl = Controls.QuickMovementPullDown },
    { type = "D", label = "LOC_OPTIONS_AUTO_END_TURN", ctrl = Controls.AutoEndTurnPullDown },
    { type = "D", label = "LOC_OPTIONS_CITY_RANGE_ATTACK", ctrl = Controls.CityRangeAttackTurnBlockingPullDown },
    { type = "D", label = "LOC_OPTIONS_TUNER",         ctrl = Controls.TunerPullDown },
    {
        type = "D",
        labelFn = function() return Controls.AutoDownloadLabel:GetText() end,
        ctrl = Controls.AutoDownloadPullDown,
        when = function() return not Controls.AutoDownloadPullDown:IsHidden() end,
    },
    { type = "D", label = "LOC_OPTIONS_TUTORIAL",            ctrl = Controls.TutorialPullDown },
    { type = "D", label = "LOC_OPTIONS_TURNS_BETWEEN_AUTOSAVES", ctrl = Controls.SaveFrequencyPullDown },
    { type = "D", label = "LOC_OPTIONS_AUTOSAVES_TO_KEEP",   ctrl = Controls.SaveKeepPullDown },
    {
        type = "X",
        build = function()      -- Time-of-day slider (continuous; replicates vanilla callback)
            return W_ContSlider(
                Locale.Lookup("LOC_OPTIONS_TIME_OF_DAY"),
                Controls.TODSlider, Controls.TODText,
                function(v)
                    local fTime = v * TIME_SCALE
                    Options.SetGraphicsOption("General", "DefaultTimeOfDay", fTime, 0)
                    UI.SetAmbientTimeOfDay(fTime)
                    UpdateTimeLabel(fTime)
                end)
        end,
    },
    { type = "C", ctrl = Controls.TimeOfDayCheckbox },
    { type = "E", label = "LOC_OPTIONS_LAN_PLAYER_NAME", ctrl = Controls.LANPlayerNameEdit },
    { type = "E", label = "LOC_OPTIONS_WEBHOOK_URL", ctrl = Controls.PBCTurnWebhookEdit },
    { type = "D", label = "LOC_OPTIONS_WEBHOOK_FREQ", ctrl = Controls.TurnWebhookFreqPullDown },
}

local graphicsBaseSpecs = {
    {
        type = "X",
        build = function()      -- Adapter pulldown (lazy; not via PopulateComboBox)
            return W_CustomDropdown(
                Locale.Lookup("LOC_OPTIONS_VIDEO_ADAPTER_TEXT"),
                Controls.AdapterPullDown,
                function()
                    local out = {}
                    for i, v in pairs(Options.GetAvailableDisplayAdapters()) do
                        table.insert(out, { label = v, value = i })
                    end
                    return out
                end,
                function(deviceIdx)
                    local adapters = Options.GetAvailableDisplayAdapters()
                    local label = adapters and adapters[deviceIdx] or nil
                    if label and Controls.AdapterPullDown:GetButton() then
                        Controls.AdapterPullDown:GetButton():SetText(label)
                    end
                    Options.SetAppOption("Video", "DeviceID", deviceIdx)
                    Controls.ConfirmButton:SetDisabled(false)
                    _PromptRestartApp = true
                end)
        end,
    },
    { type = "C", ctrl = Controls.MultiGPUCheckbox },
    {
        type = "X",
        build = function()      -- Resolution pulldown (lazy; uses m_resModes)
            return W_CustomDropdown(
                Locale.Lookup("LOC_OPTIONS_VIDEO_RESOLUTION_TEXT"),
                Controls.ResolutionPullDown,
                function()
                    local out = {}
                    for i, mode in ipairs(m_resModes) do
                        table.insert(out, { label = mode.label, value = i })
                    end
                    return out
                end,
                function(modeIdx)
                    local mode = m_resModes[modeIdx]
                    if not mode then return end
                    Options.SetAppOption("Video", "RenderWidth", mode.w)
                    Options.SetAppOption("Video", "RenderHeight", mode.h)
                    Options.SetGraphicsOption("Video", "RefreshRateInHz", mode.hz)
                    if Controls.ResolutionPullDown:GetButton() then
                        Controls.ResolutionPullDown:GetButton():SetText(mode.label)
                    end
                    Controls.ConfirmButton:SetDisabled(false)
                    _PromptResolutionAck = (Options.GetAppOption("Video", "FullScreen") == FULLSCREEN_OPTION)
                end)
        end,
    },
    { type = "D", label = "LOC_OPTIONS_VIDEO_UI_UPSCALE_TEXT", ctrl = Controls.UIScalePulldown },
    { type = "D", label = "LOC_OPTIONS_VIDEO_WINDOW_MODE_TEXT", ctrl = Controls.FullScreenPullDown },
    { type = "D", label = "LOC_OPTIONS_VIDEO_MSAA_TEXT", ctrl = Controls.MSAAPullDown },
    { type = "S", label = "LOC_OPTIONS_VIDEO_PERFORMANCE_TEXT", ctrl = Controls.PerformanceSlider, val = Controls.PerformanceValue },
    { type = "S", label = "LOC_OPTIONS_VIDEO_MEMORY_TEXT", ctrl = Controls.MemorySlider, val = Controls.MemoryValue },
    {
        type = "X",
        build = function()
            return W_Button(Controls.AdvancedGraphicsOptions, function() OnToggleAdvancedOptions() end)
        end,
    },
}

local graphicsAdvSpecs = {
    { adv = true, type = "C", ctrl = Controls.VSyncEnabledCheckbox },
    { adv = true, type = "D", label = "LOC_OPTIONS_PERFORMANCE_TICK_INTERVAL_TEXT", ctrl = Controls.TickIntervalPullDown },
    { adv = true, type = "C", ctrl = Controls.AssetTextureResolutionCheckbox },
    { adv = true, type = "D", label = "LOC_OPTIONS_VIDEO_VFX_DETAIL_LEVEL_TEXT", ctrl = Controls.VFXDetailLevelPullDown },
    { adv = true, type = "C", ctrl = Controls.LightingBloomEnabledCheckbox },
    { adv = true, type = "C", ctrl = Controls.LightingDynamicLightingEnabledCheckbox },
    { adv = true, type = "C", ctrl = Controls.ShadowsEnabledCheckbox },
    { adv = true, type = "D", label = "LOC_OPTIONS_SHADOWS_RESOLUTION_TEXT", ctrl = Controls.ShadowsResolutionPullDown },
    { adv = true, type = "C", ctrl = Controls.CloudShadowsEnabledCheckbox },
    { adv = true, type = "C", ctrl = Controls.SSOverlayEnabledCheckbox },
    { adv = true, type = "D", label = "LOC_OPTIONS_TERRAIN_QUALITY_TOOLTIP", ctrl = Controls.TerrainQualityPullDown },
    { adv = true, type = "C", ctrl = Controls.TerrainSynthesisCheckbox },
    { adv = true, type = "C", ctrl = Controls.TerrainTextureResolutionCheckbox },
    { adv = true, type = "C", ctrl = Controls.TerrainShaderCheckbox },
    { adv = true, type = "C", ctrl = Controls.TerrainAOEnabledCheckbox },
    { adv = true, type = "D", label = "LOC_OPTIONS_LIGHTING_AO_RENDER_RESOLUTION_TOOLTIP", ctrl = Controls.TerrainAOResolutionPullDown },
    { adv = true, type = "C", ctrl = Controls.TerrainClutterCheckbox },
    { adv = true, type = "C", ctrl = Controls.WaterResolutionCheckbox },
    { adv = true, type = "C", ctrl = Controls.WaterShaderCheckbox },
    { adv = true, type = "D", label = "LOC_OPTIONS_REFLECTION_PASSES_TOOLTIP", ctrl = Controls.ReflectionPassesPullDown },
    { adv = true, type = "D", label = "LOC_OPTIONS_LEADER_QUALITY_TOOLTIP", ctrl = Controls.LeaderQualityPullDown },
    { adv = true, type = "C", ctrl = Controls.MotionBlurEnabledCheckbox },
}

local audioTabSpecs = {
    { type = "V", label = "LOC_OPTIONS_MASTER_VOLUME",  ctrl = Controls.MasterVolSlider, grp = "Sound", key = "Master Volume",   snd = "Bus_Feedback_Master" },
    { type = "V", label = "LOC_OPTIONS_MUSIC_VOLUME",   ctrl = Controls.MusicVolSlider,  grp = "Sound", key = "Music Volume",    snd = nil },
    { type = "V", label = "LOC_OPTIONS_EFFECTS_VOLUME", ctrl = Controls.SFXVolSlider,    grp = "Sound", key = "SFX Volume",      snd = "Bus_Feedback_SFX" },
    { type = "V", label = "LOC_OPTIONS_AMBIENT_VOLUME", ctrl = Controls.AmbVolSlider,    grp = "Sound", key = "Ambience Volume", snd = "Bus_Feedback_Ambience" },
    { type = "V", label = "LOC_OPTIONS_SPEECH_VOLUME",  ctrl = Controls.SpeechVolSlider, grp = "Sound", key = "Speech Volume",   snd = "Bus_Feedback_Speech" },
    { type = "C", ctrl = Controls.MuteFocusCheckbox },
}

local interfaceTabSpecs = {
    { type = "D", label = "LOC_OPTIONS_INTERFACE_CLOCK_FORMAT",                 ctrl = Controls.ClockFormat },
    { type = "D", label = "LOC_OPTIONS_INTERFACE_PLAYBYCLOUD_END_TURN_BEHAVIOR", ctrl = Controls.PlayByCloudEndTurnBehavior },
    { type = "D", label = "LOC_OPTIONS_INTERFACE_PLAYBYCLOUD_READY_BEHAVIOR",   ctrl = Controls.PlayByCloudClientReadyBehavior },
    { type = "D", label = "LOC_OPTIONS_INTERFACE_COLOR_BLINDNESS_ADAPTATION",   ctrl = Controls.ColorblindAdaptation },
    { type = "D", label = "LOC_OPTIONS_INTERFACE_LIGHTING",                     ctrl = Controls.RGBControl },
    { type = "D", label = "LOC_OPTIONS_STRATEGIC_VIEW_START",                   ctrl = Controls.StartInStrategicView },
    { type = "D", label = "LOC_OPTIONS_INTERFACE_GRAB_MOUSE",                   ctrl = Controls.MouseGrabPullDown },
    { type = "D", label = "LOC_OPTIONS_INTERFACE_EDGE_SCROLL",                  ctrl = Controls.EdgeScrollPullDown },
    { type = "D", label = "LOC_OPTIONS_INTERFACE_OPEN_TO_PROD_QUEUE",           ctrl = Controls.AutoProdQueuePullDown },
    { type = "D", label = "LOC_OPTIONS_INTERFACE_FORCE_CLICK_TO_DRAG",          ctrl = Controls.ReplaceDragWithClickPullDown },
    { type = "D", label = "LOC_OPTIONS_AUTO_UNIT_CYCLING",                      ctrl = Controls.UnitCyclingPullDown },
    { type = "D", label = "LOC_OPTIONS_RIBBON_STATS_LABEL",                     ctrl = Controls.RibbonStatsPullDown },
    { type = "S", label = "LOC_OPTIONS_CHAT_TEXT_SIZE",                         ctrl = Controls.ChatTextSizeSlider,    val = Controls.ChatTextValue },
    { type = "S", label = "LOC_OPTIONS_INTERFACE_MINIMAP_SIZE",                 ctrl = Controls.MinimapSizeSlider },
    { type = "S", label = "LOC_OPTIONS_PLOT_TOOLTIP_DELAY",                     ctrl = Controls.PlotToolTipDelaySlider, val = Controls.PlotToolTipDelayValue },
    {
        type = "X",
        build = function()
            return W_ContSlider(
                Locale.Lookup("LOC_OPTIONS_SCROLL_SPEED"),
                Controls.ScrollSpeedSlider, Controls.ScrollSpeedValue,
                function(v)
                    local adj = math.clamp(MIN_SCROLL_SPEED + MAX_SCROLL_SPEED * v, MIN_SCROLL_SPEED, MAX_SCROLL_SPEED)
                    Options.SetUserOption("Interface", "ScrollSpeed", adj)
                    Controls.ScrollSpeedValue:LocalizeAndSetText("LOC_OPTIONS_SCROLL_SPEED_VALUE", adj * 100)
                end)
        end,
    },
    {
        type = "X",
        build = function()
            return W_ContSlider(
                Locale.Lookup("LOC_OPTIONS_SCROLL_TEXT_SPEED"),
                Controls.ScrollTextSpeedSlider, Controls.ScrollTextSpeedValue,
                function(v)
                    local adj = math.clamp(MIN_SCROLL_TEXT_SPEED + MAX_SCROLL_SPEED * v, MIN_SCROLL_TEXT_SPEED, MAX_SCROLL_TEXT_SPEED)
                    Options.SetUserOption("Interface", "ScrollTextSpeed", adj)
                    Controls.ScrollTextSpeedValue:LocalizeAndSetText("LOC_OPTIONS_SCROLL_TEXT_SPEED_VALUE", adj * 100)
                end)
        end,
    },
    { type = "C", ctrl = Controls.TouchInputCheckbox },
    { type = "C", ctrl = Controls.HistoricMomentsAnimCheckbox },
}

local appTabSpecs = {
    { type = "D", label = "LOC_OPTIONS_APP_SHOW_MOVIE", ctrl = Controls.ShowIntroPullDown },
    { type = "C", ctrl = Controls.WarnAboutModsCheckbox },
}

local langTabSpecs = {
    { type = "D", label = "LOC_OPTIONS_DISPLAY_LANGUAGE", ctrl = Controls.DisplayLanguagePullDown },
    { type = "D", label = "LOC_OPTIONS_SPOKEN_LANGUAGE",  ctrl = Controls.SpokenLanguagePullDown },
    { type = "C", ctrl = Controls.EnableSubtitlesCheckbox },
}

---Map vanilla tab panel control -> spec list (or special key for keybindings).
---Each tab page is laid out as [primary container, Confirm, Reset]. The
---primary container is a List of option widgets for normal tabs, or the
---Key Bindings Tree on the keybindings tab.
local function PopulateTabPage(tabEntry, tabPage, tabIdx)
    local panel = tabEntry[2]
    local primary
    if panel == Controls.KeyBindings then
        keysTree = mgr:CreateWidget("CAIOptions_KeysTree", "Tree")
        primary = keysTree
    else
        primary = mgr:CreateWidget("CAIOptions_Page" .. tabIdx .. "_List", "List")
        if panel == Controls.GameOptions then
            AddSpecsTo(primary, gameTabSpecs)
        elseif panel == Controls.GraphicsOptions then
            AddSpecsTo(primary, graphicsBaseSpecs)
            AddSpecsTo(primary, graphicsAdvSpecs)
        elseif panel == Controls.AudioOptions then
            AddSpecsTo(primary, audioTabSpecs)
        elseif panel == Controls.InterfaceOptions then
            AddSpecsTo(primary, interfaceTabSpecs)
        elseif panel == Controls.ApplicationOptions then
            AddSpecsTo(primary, appTabSpecs)
        elseif panel == Controls.LanguageOptions then
            AddSpecsTo(primary, langTabSpecs)
        end
    end
    tabPage:AddChild(primary)
    if panel == Controls.KeyBindings then
        local resetDefaultBtn = mgr:CreateWidget(mgr:GenerateWidgetId("CAIKeys_ResetDefault"), "Button", {
            Label = function() return Locale.Lookup("LOC_CAI_KEYBINDS_RESET_DEFAULT") end,
        })
        resetDefaultBtn:SetFocusSound("Main_Menu_Mouse_Over")
        resetDefaultBtn:On("activate", OpenKeysResetDialog)
        tabPage:AddChild(resetDefaultBtn)
    end
    tabPage:AddChild(W_Button(Controls.ConfirmButton, function() Controls.ConfirmButton:DoLeftClick() end))
    tabPage:AddChild(W_Button(Controls.ResetButton,   function() Controls.ResetButton:DoLeftClick() end))
end

-- ---------------------------------------------------------------------------
-- Root + lifecycle
-- ---------------------------------------------------------------------------

local CloseOptions

local function BuildOptionsRoot()
    if optionsRoot then return end
    optionsRoot = mgr:CreateWidget("CAIOptions_Root", "Panel", {
        Label          = function() return Locale.Lookup("LOC_OPTIONS_TITLE") end,
        SpeechSettings = { Role = false },
    })

    tabs = mgr:CreateWidget("CAIOptions_Tabs", "TabControl", {
        Label = function() return Locale.Lookup("LOC_OPTIONS_TITLE") end,
    })
    tabs:SetWrapAround(true)
    optionsRoot:AddChild(tabs)

    m_tabPages = {}
    for i, tabEntry in ipairs(m_tabs) do
        local titleKey = tabEntry[3]
        local page = tabs:AddPage(function() return Locale.Lookup(titleKey) end)
        m_tabPages[i] = page
        PopulateTabPage(tabEntry, page, i)
    end

    -- Mirror vanilla -> CAI tab changes
    tabs:On("value_changed", function(_, idx)
        if m_suppressTabSync then return end
        local tabEntry = m_tabs[idx]
        if not tabEntry then return end
        m_suppressTabSync = true
        OnSelectTab(tabEntry)
        m_suppressTabSync = false
    end)
end

CloseOptions = function()
    if rootPushed and optionsRoot then
        mgr:RemoveFromStack(optionsRoot:GetId())
    end
    CloseKeysResetDialog()
    rootPushed   = false
    optionsRoot  = nil
    tabs         = nil
    keysTree     = nil
    m_tabPages   = {}
end

-- ---------------------------------------------------------------------------
-- Vanilla wraps
-- ---------------------------------------------------------------------------

OnShow = WrapFunc(OnShow, function(orig)
    -- A covered front-end session still owns its unsaved settings and checkpoint.
    if rootPushed then return end
    orig() -- vanilla populates Controls + m_ctrlData via the Populate* wraps
    BuildOptionsRoot()
    RebuildKeyBindingsTree()
    optionsRoot:On("dismiss", function() OnCancel() end)
    mgr:Push(optionsRoot, { priority = PopupPriority.Current })
    rootPushed = true
end)

Events.OptionsSaved.Add(function()
    if not ContextPtr:IsHidden() then
        Speak(Locale.Lookup("LOC_CAI_OPTIONS_SAVED"))
    end
end)

Events.OptionsReset.Add(function()
    if not ContextPtr:IsHidden() then
        Speak(Locale.Lookup("LOC_CAI_OPTIONS_RESET"))
    end
end)

-- The keybindings infrastructure is set up inside Initialize() ->
-- InitializeKeyBinding(), where RefreshKeyBinding becomes a global. Wrap after
-- Initialize() runs so we catch every refresh (initial, post-bind, post-clear,
-- OnCancel).
Initialize = WrapFunc(Initialize, function(orig)
    orig()
    if RefreshKeyBinding then
        RefreshKeyBinding = WrapFunc(RefreshKeyBinding, function(orig_refresh)
            orig_refresh()
            RebuildKeyBindingsTree()
        end)
    end
end)

-- Mirror vanilla tab switches into the CAI TabControl so mouse-driven tab
-- clicks update the screen reader state too.
OnSelectTab = WrapFunc(OnSelectTab, function(orig, tab)
    orig(tab)
    if m_suppressTabSync or not tabs then return end
    local idx
    if type(tab) == "number" then
        idx = tab
    else
        for i, t in ipairs(m_tabs) do if t == tab then idx = i; break end end
    end
    if not idx then return end
    m_suppressTabSync = true
    tabs:SetActivePage(idx)
    m_suppressTabSync = false
end)

-- Route input through the manager first; fall back to vanilla on non-consumes.
-- Wrap returns true on mgr consume so vanilla's handler doesn't double-fire.
InputHandler = WrapFunc(InputHandler, function(orig, inputStruct)
    if mgr then
        local handled = mgr:HandleInput(inputStruct)
        if handled then return true end
    end
    return orig(inputStruct)
end)

OnCancel = WrapFunc(OnCancel, function(orig)
    if not IsInGame() then CloseOptions() end
    return orig()
end)

ContextPtr:SetHideHandler(function()
    if IsInGame() then CloseOptions() end
end)
ContextPtr:SetUpdate(CAI_OnUpdate)
--#End of accessibility integration
Initialize();
