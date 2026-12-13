#pragma once

#include <typeinfo>

class Settings
{
public:
	[[nodiscard]] static Settings* GetSingleton();

	void Load();
	void MigrateDeprecatedTweaks(CSimpleIniA& a_ini);

	struct Fixes
	{
		void Load(CSimpleIniA& a_ini);

		bool fixToggleScriptSave{ true };
		bool fixScriptPageAllocation{ true };
		bool fixIsHostileToActorCrash{ true };
		bool fixDelayedScriptBreakage{ true };
		bool fixRecursionOverflow{ true };
	} fixes;

	struct VMTweaks
	{
		void Load(CSimpleIniA& a_ini);

		std::uint32_t maxOpsPerFrame{ 500 };
		int stackDumpTimeoutThreshold{ 15000 };
		bool enableDocStrings{ true };
		bool enableDebugInfo{ true };
	} VMtweaks;

	struct LoggerTweaks
	{
		void Load(CSimpleIniA& a_ini);

		bool disableGetFormFromFile{ false };
		bool improveBaseTypeMismatch{ true };
		bool improveValidateArgsErrors{ true };
		bool disableNoPropertyOnScript{ false };
		bool disableMissingScriptError{ false };
		bool summarizeStackDumps{ true };
	} loggertweaks;

	struct Experimental
	{
		void Load(CSimpleIniA& a_ini);

		bool speedUpNativeCalls{ false };

		std::string classesToExcludeFromSpeedUp{ "UI, ConsoleUtil, PO3_SKSEFunctions, MfgConsole, MFGConsoleFunc, Input, Debug, Utility, PapyrusTweaks, Quest" };

		std::string methodPrefixesToExcludeFromSpeedup{
			/* Default blocks all vanilla functions that aren't read-only */
			"Activate, Add, Advance, Allow, Attach, Apply, Block, Cast, Change, Clear, Close, Complete, Create, Damage, Delete, Disable, Disallow, Dismount, Dispel, DoCombatSpellApply, Draw, Drop, Enable, End, Equip, Evaluate, Fade, Fail, Fire, Force, GetAnimation, GetQuest, Hide, Hold, Ignore, Increment, Keep, Kill, Knock, Learn, Load, Lock, Mod, Move, Mute, Open, Place, Play, Pop, Precache, Process, Push, Queue, Quit, Regenerate, Register, Release, RemoteCast, Remove, Request, Reset, Restore, Resurrect, Revert, Save, Say, Send, Serve, Set, Shake, Sheath, Show, Start, Stop, Teach, TempClone, Tether, Toggle, Translate, Trap, Trigger, Try, Unequip, Unlock, UnMute, UnPause, Update, Unregister"
		};

		bool bypassMemoryLimit{ false };

		bool bypassCorruptedSave{ false };

		bool disableScriptsInPlayroom{ false };

	} experimental;

private:
	struct detail
	{
		template <class T>
		static void get_value(CSimpleIniA& a_ini, T& a_value, const char* a_section, const char* a_key, const char* a_comment)
		{
			if constexpr (std::is_same_v<bool, T>) {
				a_value = a_ini.GetBoolValue(a_section, a_key, a_value);
				a_ini.SetBoolValue(a_section, a_key, a_value, a_comment);

				GetSingleton()->settingsMap.emplace(a_key, a_value);
			} else if constexpr (std::is_floating_point_v<T>) {
				a_value = static_cast<T>(a_ini.GetDoubleValue(a_section, a_key, a_value));
				a_ini.SetDoubleValue(a_section, a_key, a_value, a_comment);

				GetSingleton()->settingsMap.emplace(a_key, a_value != 1.0);
			} else if constexpr (std::is_arithmetic_v<T> || std::is_enum_v<T>) {
				const auto defaultValue = std::to_string(a_value);
				const auto* rawValue = a_ini.GetValue(a_section, a_key, defaultValue.c_str());
				try {
					a_value = string::lexical_cast<T>(rawValue);
				} catch (const std::exception& e) {
					logger::warn("Invalid value for {}.{}: '{}' ({}: {})", a_section, a_key, rawValue, typeid(e).name(), e.what());
				}
				a_ini.SetValue(a_section, a_key, std::to_string(a_value).c_str(), a_comment);

				GetSingleton()->settingsMap.emplace(a_key, a_value != 0);
			} else {
				a_value = a_ini.GetValue(a_section, a_key, a_value.c_str());
				a_ini.SetValue(a_section, a_key, a_value.c_str(), a_comment);
			}
		}
	};

	std::unordered_map<std::string, bool> settingsMap{};
};
