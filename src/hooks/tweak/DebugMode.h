#pragma once
#include "configuration/Settings.h"
#include "hooks/Hooks.h"

namespace hooks::tweak::debugmode
{
	using VM = RE::BSScript::Internal::VirtualMachine;
	using StackID = RE::VMStackID;

	struct EnableLoadDocStrings
	{
		static RE::BSScript::CompiledScriptLoader* thunk(
			RE::BSScript::CompiledScriptLoader* a_unmadeSelf,
			RE::SkyrimScript::Logger* a_logger,
			bool a_loadDebugInformation,
			[[maybe_unused]] bool a_loadDocStrings
		);

		static inline REL::Relocation<decltype(&thunk)> func;

		static std::uintptr_t GetLoaderConstructorCallAddress()
		{
			REL::Relocation<std::uintptr_t> target{ RELOCATION_ID(53108, 53919) };

			// 1.7.99 introduced additional initialization instructions before this
			// call.  The former AE offset (0x664) lands inside an instruction on
			// 1.7.99+, corrupting its RIP-relative displacement when patched.
			// 1.7.104 verified: 0x1409D5DFC is `CALL 0x1414A40B0` (E8 AF E2 AC 00),
			// the BSScript::CompiledScriptLoader ctor.  The previous 0x672
			// (0x1409D5DD2) is the SimpleAllocMemoryPagePolicy ctor call instead.
			if (REL::Module::IsAE() &&
				REL::Module::get().version().compare(REL::Version{ 1, 7, 99, 0 }) != std::strong_ordering::less) {
				return target.address() + 0x69C;
			}

			return target.address() + (REL::Module::IsAE() ? 0x664 : 0x604);
		}

		// Hook the SkyrimVM's constructor that constructs CompiledScriptLoader, to enable doc string loading
		// This plays well with the load debug information hook
		static void Install()
		{
			if (!Settings::GetSingleton()->VMtweaks.enableDocStrings) {
				return;
			}
			const auto target = GetLoaderConstructorCallAddress();
			stl::write_thunk_call<EnableLoadDocStrings>(target);
			logger::info("EnableLoadDocStrings hooked at address {:x}", target);
		}

		REGISTER_HOOK(EnableLoadDocStrings)
		REGISTER_HOOK_THUNK(1)
	};

	struct EnableLoadDebugInformation
	{
		static RE::BSScript::CompiledScriptLoader* thunk(
			RE::BSScript::CompiledScriptLoader* a_unmadeSelf,
			RE::SkyrimScript::Logger* a_logger, [[maybe_unused]]
			bool a_loadDebugInformation,
			bool a_loadDocStrings
		);

		static inline REL::Relocation<decltype(&thunk)> func;

		// Hook the SkyrimVM's constructor that constructs CompiledScriptLoader, to enable debug information loading
		// This thunk hook plays well with the doc string hook
		static void Install()
		{
			if (!Settings::GetSingleton()->VMtweaks.enableDebugInfo) {
				return;
			}
			const auto target = EnableLoadDocStrings::GetLoaderConstructorCallAddress();
			stl::write_thunk_call<EnableLoadDebugInformation>(target);
			logger::info("EnableLoadDebugInformation hooked at address {:x}", target);
		}

		REGISTER_HOOK(EnableLoadDebugInformation)
		REGISTER_HOOK_THUNK(1);
	};
}
