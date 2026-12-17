using UnrealBuildTool;
public class RematchLikeTarget : TargetRules
{
	public RematchLikeTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Game;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("RematchLike");
	}
}
