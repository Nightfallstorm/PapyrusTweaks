#include "PCH.h"
#include <algorithm>

#include "Version.h"
#include "api/Papyrus.h"
#include "configuration/Settings.h"
#include "hooks/Hooks.h"

void MessageHandler(SKSE::MessagingInterface::Message* a_message)
{
	switch (a_message->type) {
	case SKSE::MessagingInterface::kPreLoadGame:
	case SKSE::MessagingInterface::kNewGame:
	case SKSE::MessagingInterface::kPostLoad:
	case SKSE::MessagingInterface::kPostLoadGame:
	case SKSE::MessagingInterface::kPostPostLoad:
	default:
		break;
	}
}

void InitializeLog()
{
	auto path = logger::log_directory();
	if (!path) {
		return;
	}

	*path /= std::string(Version::PROJECT);
	*path += ".log"sv;
	auto sink = std::make_shared<spdlog::sinks::basic_file_sink_mt>(path->string(), true);

	auto log = std::make_shared<spdlog::logger>("global log"s, std::move(sink));

	log->set_level(spdlog::level::info);
	log->flush_on(spdlog::level::info);

	spdlog::set_default_logger(std::move(log));
	spdlog::set_pattern("[%H:%M:%S:%e] %v"s);

	logger::info("{} v{}", Version::PROJECT, Version::NAME);
}

using PD = SKSE::PluginDeclaration;

SKSEPluginInfo(
	.Version = PD::VersionNumber{ Version::MAJOR, Version::MINOR, Version::PATCH },
	.Name = PD::String<256>{ Version::PROJECT },
	.Author = PD::String<256>{ "Nightfallstorm" },
	.SupportEmail = PD::String<252>{ "" },
	.StructCompatibility = SKSE::StructCompatibility::Independent,
	.RuntimeCompatibility = SKSE::VersionIndependence::AddressLibrary,
	.MinimumSKSEVersion = PD::VersionNumber{ 0 }
);

SKSE_PLUGIN_LOAD(const SKSE::LoadInterface* a_skse)
{
	InitializeLog();
	logger::info("loaded plugin");

	SKSE::Init(a_skse, { .log = false });

	const auto requestedTrampolineSize = hooks::getHookTrampolineSize();
	const auto trampolineSize = (std::max)(static_cast<std::uint32_t>(requestedTrampolineSize + 0x200), static_cast<std::uint32_t>(0x800));
	SKSE::AllocTrampoline(trampolineSize);
	logger::info("Allocated {} byte trampoline ({} bytes requested by registered hooks)", trampolineSize, requestedTrampolineSize);

	auto messaging = SKSE::GetMessagingInterface();
	messaging->RegisterListener(MessageHandler);

	try {
		Settings::GetSingleton()->Load();
	} catch (...) {
		logger::error("Exception caught when loading settings! Default settings will be used");
	}

	hooks::InstallHooks();

	logger::info("Trampoline usage: {}/{} bytes", SKSE::GetTrampoline().allocated_size(), SKSE::GetTrampoline().capacity());
	logger::info("Hooks installed");

	auto papyrus = SKSE::GetPapyrusInterface();
	papyrus->Register(Papyrus::Bind);
	return true;
}
