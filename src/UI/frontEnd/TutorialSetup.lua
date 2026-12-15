-- Copyright 2016-2018, Firaxis Games
-- Tutorial Setup Screen

include("SetupParameters");

g_TutorialModId = "17462E0F-1EE1-4819-AAAA-052B5896B02A";
g_GameParameters = nil;		-- Game Parameters.
local m_isMoviePaused:boolean = false;


-------------------------------------------------------------------------------
-- Setup Parameter overrides.
-------------------------------------------------------------------------------
function SinglePlayerGameParameters(o, parameter)

	-- Ignore player specific parameters.
	if(parameter.ConfigurationGroup == "Player") then
		return false;
	end

	-- Single-Player only.
	return parameter.SupportsSinglePlayer;
end

-------------------------------------------------------------------------------
-- Event Listeners
-------------------------------------------------------------------------------
Events.FinishedGameplayContentConfigure.Add(function(result)
	if(result.Success) then
		if(ConstructParameters()) then
			Controls.StatusPanel:SetHide(true);
			Controls.TutorialPanel:SetHide(false);		
		end
	else
		 Controls.Status:SetText("[COLOR_RED]There was an error loading the tutorial.[ENDCOLOR]");	
	end
end);

------------------------------------------------------------------    
function EnsureTutorialIsEnabled()

	 --Configure UI first
	 Controls.TutorialPanel:SetHide(true);
	 Controls.StatusPanel:SetHide(false);
	 Controls.Status:SetText("Enabling the Tutorial Mod...");

	 -- Configure Mods
	local tutorialHandle = Modding.GetModHandle(g_TutorialModId);
	if(tutorialHandle == nil) then
		 Controls.Status:SetText("[COLOR_RED]The tutorial mod could not be found.[ENDCOLOR]");
	else
		if(not tutorialEnabled) then
			GameConfiguration.AddEnabledMods(tutorialHandle, true);
		end
	end
end

function ConstructParameters()
	
	-- Construct new parameters.
	g_GameParameters = SetupParameters.new();	
	g_GameParameters.Parameter_GetRelevant = SinglePlayerGameParameters;


	g_GameParameters:Initialize();		-- Perform any initialization.
	g_GameParameters:FullRefresh();		-- Perform a full refresh before configuring.

	-- Obtain the parameter 'Ruleset' and set it to the value 'RULESET_TUTORIAL'.
	local ruleset = g_GameParameters.Parameters["Ruleset"];

	if(ruleset == nil) then
		print("Cannot find Tutorial ruleset :( :( ");
		return false;
	end

	local tutorial_ruleset;
	if(ruleset) then
		for i,v in ipairs(ruleset.Values) do
			if(v.Value == "RULESET_TUTORIAL") then
				tutorial_ruleset = v;
			end
		end
	end
	
	-- Set the ruleset to be the tutorial.
	if(ruleset and tutorial_ruleset) then
		g_GameParameters:SetParameterValue(ruleset, tutorial_ruleset);

		-- We've set the new value, now refresh and reconcile.
		g_GameParameters:FullRefresh();

		-- KLUDGE CODE
		-- The map size change in setup parameters is not executing this properly.
		-- Ideally, setting the map size will also set min,max, and default players.
		-- The parameter code will then call the proper methods to adjust.
		MapConfiguration.SetMaxMajorPlayers(2);
		GameConfiguration.SetParticipatingPlayerCount(2);
		-- END KLUDGE CODE
			
		return true;
	else
		return false;
	end
end

function TeardownParameters()
	if(g_GameParameters) then
		g_GameParameters:Shutdown();
		g_GameParameters = nil;
	end
end

------------------------------------------------------------------    
function OnShow()
	EnsureTutorialIsEnabled();
	Controls.IntroMovieContainer:RegisterCallback(  Mouse.eLClick, OnClickStopMovie );
	Controls.IntroMovieContainer:SetHide( false );

    UI.StartStopMenuMusic(false);
	Controls.IntroMovie:SetMovieFinishedCallback( OnFinishMoviePlayback );	
	Controls.IntroMovie:SetMovie("TUT_INTRO.bk2");	
	Controls.IntroMovie:Play();	
	UI.PlaySound("Play_Cinematic_Tutorial_Intro");
	m_isMoviePaused = false;
end

-- ===========================================================================
function OnHide()
	TeardownParameters();
end


------------------------------------------------------------------    
---- Button Handlers
------------------------------------------------------------------    
function OnLeader1()
	local player0 = PlayerConfigurations[0];
	if(player0) then
		player0:SetLeaderTypeName("LEADER_CLEOPATRA");
	end

	-- Kludge.
	-- Ideally, Player slot 1 would be set to "RANDOM_UNIQUE".
	local player1 = PlayerConfigurations[1];
	if(player1) then
		player1:SetLeaderTypeName("LEADER_GILGAMESH");
	end

	if Events.SetGameEntryMethod then Events.SetGameEntryMethod("Tutorial Leader 1"); end	-- absent on the older Epic build
	Network.HostGame(ServerType.SERVER_TYPE_NONE);
end
Controls.Leader1Start:RegisterCallback( Mouse.eLClick, OnLeader1 );
----------------------------------------------------------------   
function OnLeader2()
	local player0 = PlayerConfigurations[0];
	if(player0) then
		player0:SetLeaderTypeName("LEADER_GILGAMESH");
	end

	-- Kludge.
	-- Ideally, Player slot 1 would be set to "RANDOM_UNIQUE".
	local player1 = PlayerConfigurations[1];
	if(player1) then
		player1:SetLeaderTypeName("LEADER_CLEOPATRA");
	end

	if Events.SetGameEntryMethod then Events.SetGameEntryMethod("Tutorial Leader 2"); end	-- absent on the older Epic build
	Network.HostGame(ServerType.SERVER_TYPE_NONE);
end

----------------------------------------------------------------    
function OnBackButton()
	
	-- We are exiting out of the tutorial setup menu.
	-- Let's make sure the game config matches what the 
	-- user enabled.
	GameConfiguration.UpdateEnabledMods();
	UIManager:DequeuePopup( ContextPtr );
end

-- ===========================================================================
function StopMovie()
	Controls.IntroMovieContainer:ClearCallback(  Mouse.eLClick );	
	Controls.IntroMovieContainer:SetHide( true );
    UI.StartStopMenuMusic(true);
	UI.PlaySound("Stop_Cinematic_Tutorial_Intro");
end

-- ===========================================================================
--	Stopping movie by clicking it.
-- ===========================================================================
function OnClickStopMovie()
	StopMovie();
end

-- ===========================================================================
--	Stopping movie because it finished playing.
-- ===========================================================================
function OnFinishMoviePlayback()
	StopMovie();
end

-- ===========================================================================
function IsMovieHandling( pInputStruct:table)

	if Controls.IntroMovie:IsPlaying() then
		local uiMsg = pInputStruct:GetMessageType();	
		if uiMsg == KeyEvents.KeyUp then
			local uiKey = pInputStruct:GetKey();
			if uiKey == Keys.VK_ESCAPE or uiKey == Keys.VK_RETURN then
				StopMovie();
				return true;			
			end
		elseif uiMsg == MouseEvents.LButtonUp then
			StopMovie();
			return true;			
		end
	end
	return false;		
end

-- ===========================================================================
-- Input handling
-- ===========================================================================
function OnInputHandler( pInputStruct:table )

	local uiMsg :number = pInputStruct:GetMessageType();
	if uiMsg == KeyEvents.KeyUp then
		local uiKey :number = pInputStruct:GetKey();
		if Controls.IntroMovie:IsPlaying() and not Controls.IntroMovieContainer:IsHidden() then					
			if uiKey == Keys.VK_ESCAPE or uiKey == Keys.VK_RETURN then
				StopMovie();
				return true;
			end
		else
			if uiKey == Keys.VK_ESCAPE then
				OnBackButton();
				return true;
			end
		end
	end
	
	return false;
end


-- ===========================================================================
--	Handle Window Sizing
-- ===========================================================================
function Resize()
	local screenX, screenY:number = UIManager:GetScreenSizeVal();
	local hideLogo = true;
	if(screenY >= Controls.MainWindow:GetSizeY() + (Controls.LogoContainer:GetSizeY()+ Controls.LogoContainer:GetOffsetY())*2) then
		hideLogo = false;
	end
	Controls.LogoContainer:SetHide(hideLogo);
	Controls.MainGrid:ReprocessAnchoring();
end

-- ===========================================================================
function OnUpdateUI( type:number, tag:string, iData1:number, iData2:number, strData1:string )   
  if type == SystemUpdateUI.ScreenResize then
    Resize();
  end
end


-- ===========================================================================
function OnUserRequestClose()
	if UIManager:IsInPopupQueue( ContextPtr ) then
		if Controls.IntroMovie:IsPlaying() then
			Controls.IntroMovie:Pause();
			UI.PlaySound("Stop_Cinematic_Tutorial_Intro");
			m_isMoviePaused = true;
		end
	end
end

-- ===========================================================================
function OnCancelAppClose()
	if UIManager:IsInPopupQueue( ContextPtr ) and m_isMoviePaused then		
		m_isMoviePaused = false;
		Controls.IntroMovie:Play();
	end
end

-- ===========================================================================
function Initialize()	

	Resize();
	
	ContextPtr:SetShowHandler( OnShow );
	ContextPtr:SetHideHandler( OnHide );
	ContextPtr:SetInputHandler( OnInputHandler, true );
	
	-- Static information we don't need to change later.
	Controls.Leader1Portrait:SetIcon("ICON_LEADER_CLEOPATRA");
	Controls.Leader2Portrait:SetIcon("ICON_LEADER_GILGAMESH");
	Controls.Leader2Start:RegisterCallback( Mouse.eLClick, OnLeader2 );
	Controls.Leader1Start:RegisterCallback( Mouse.eMouseEnter, function() UI.PlaySound("Main_Menu_Mouse_Over"); end);
	Controls.Leader2Start:RegisterCallback( Mouse.eMouseEnter, function() UI.PlaySound("Main_Menu_Mouse_Over"); end);
	Controls.CloseButton:RegisterCallback( Mouse.eLClick, OnBackButton );
	Controls.CloseButton:RegisterCallback( Mouse.eMouseEnter, function() UI.PlaySound("Main_Menu_Mouse_Over"); end);

	Events.SystemUpdateUI.Add( OnUpdateUI );
    Events.UserRequestClose.Add( OnUserRequestClose );

	LuaEvents.FrontEndPopup_CloseConfirmationWithoutAction.Add( OnCancelAppClose );
end
--#Accessibility integration
include ("caiUtils")
local mgr = CAI:GetUIManager()
local caiId = "9f4b5c2e-1a2b-4c3d-8e9f-123456789abc"
local CAI_MOVIE_PANEL_ID = "CAITutorialSetupMovie"
local HOVER_SOUND = "Main_Menu_Mouse_Over"
local CAI_Dialog = nil
local CAI_Movie = nil
local CAI_Launching = false

local function ResetLaunch()
	CAI_Launching = false
end

local function StartTutorial(orig, ...)
	if CAI_Launching then return end
	CAI_Launching = true
	return orig(...)
end

OnLeader1 = WrapFunc(OnLeader1, StartTutorial)
OnLeader2 = WrapFunc(OnLeader2, StartTutorial)
-- Vanilla registers the first leader before Initialize and the second inside it.
Controls.Leader1Start:RegisterCallback(Mouse.eLClick, OnLeader1)
Events.MultiplayerGameLaunchFailed.Add(ResetLaunch)
LuaEvents.MainMenu_LaunchError.Add(ResetLaunch)

EnsureTutorialIsEnabled = WrapFunc(EnsureTutorialIsEnabled, function(orig)
	orig()
	local caiHandle = Modding.GetModHandle(caiId)
	if caiHandle then
		GameConfiguration.AddEnabledMods(caiHandle, false)
	end
end)

local function GetTitle() return Controls.TitleLabel:GetText() end

local function MakeButton(idPrefix, control)
	local b = mgr:CreateWidget(mgr:GenerateWidgetId(idPrefix), "Button", {
		Label = function() return control:GetText() end,
	})
	b:SetFocusSound(HOVER_SOUND)
	b:On("activate", function()
		control:DoLeftClick()
	end)
	return b
end

local function PushMoviePanel()
	if CAI_Movie then return end

	CAI_Movie = mgr:CreateWidget(CAI_MOVIE_PANEL_ID, "Panel", {
		Label = function() return Locale.Lookup("LOC_CAI_ENDGAME_MOVIE_PLAYING") end,
	})

	local skipButton = mgr:CreateWidget(mgr:GenerateWidgetId("CAITutorialSetupMovieButton"), "Button", {
		Label = function() return Locale.Lookup("LOC_CAI_ENDGAME_MOVIE_SKIP") end,
		FocusKey = "tutorial-setup:movie:skip",
	})
	skipButton:SetFocusSound(HOVER_SOUND)
	skipButton:On("activate", function()
		Controls.IntroMovieContainer:DoLeftClick()
	end)
	CAI_Movie:AddChild(skipButton)

	mgr:Push(CAI_Movie, { priority = PopupPriority.Current })
end

local function RemoveMoviePanel()
	if CAI_Movie then
		mgr:RemoveFromStack(CAI_MOVIE_PANEL_ID)
		CAI_Movie = nil
	end
end

local function CloseSetup()
	if CAI_Dialog then
		mgr:RemoveFromStack(CAI_Dialog:GetId())
		CAI_Dialog = nil
	end
	RemoveMoviePanel()
end

OnBackButton = WrapFunc(OnBackButton, function(orig, ...)
	if CAI_Launching then return end
	CloseSetup()
	return orig(...)
end)

OnShow = WrapFunc(OnShow, function(orig)
	-- The native exit-cancel event resumes a paused intro. Do not restart it.
	if CAI_Dialog then return end
	ResetLaunch()
	orig()
	local content = {
		mgr:CreateWidget(mgr:GenerateWidgetId("CAITutorialSetupStaticText"), "StaticText", {
			ValueGetter = function() return Locale.Lookup("LOC_SETUP_TUTORIAL_DESCRIPTION") end,
		}),
		mgr:CreateWidget(mgr:GenerateWidgetId("CAITutorialSetupStaticText"), "StaticText", {
			ValueGetter = function() return Controls.Status:GetText() end,
			HiddenPredicate = function() return Controls.StatusPanel:IsHidden() end,
		}),
	}
	local btns = {
		MakeButton("CAITutorialSetupButton", Controls.Leader1Start),
		MakeButton("CAITutorialSetupButton", Controls.Leader2Start),
	}
	CAI_Dialog = mgr.WidgetHelpers.MakeGeneralDialog(GetTitle, btns, content)
	PushMoviePanel()
	mgr:Push(CAI_Dialog, { priority = PopupPriority.High })
end)

StopMovie = WrapFunc(StopMovie, function(orig)
	orig()
	RemoveMoviePanel()
end)

OnHide = WrapFunc(OnHide, function(orig)
	if CAI_Dialog and not CAI_Launching then return end
	if CAI_Launching and mgr and CAI:GetUIManager() == mgr then
		mgr:ShutDown()
	end
	orig()
	CloseSetup()
end)
--#End of accessibility integration
Initialize();
