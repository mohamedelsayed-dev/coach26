#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "RLGameMode.generated.h"

UENUM(BlueprintType)
enum class ERLPhase : uint8
{
	KickOff,
	FirstHalf,
	LastDefense,
	FullTime
};

class ARLBall;
class ARLCharacter;
class ARLPitch;

UCLASS()
class ARLGameMode : public AGameModeBase
{
	GENERATED_BODY()
public:
	ARLGameMode();
	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;

	UPROPERTY(BlueprintReadOnly) int32 HomeScore = 0;
	UPROPERTY(BlueprintReadOnly) int32 AwayScore = 0;
	UPROPERTY(BlueprintReadOnly) float MatchClock = 180.f;
	UPROPERTY(BlueprintReadOnly) float MatchLength = 180.f;
	UPROPERTY(BlueprintReadOnly) bool bMatchOver = false;
	UPROPERTY(BlueprintReadOnly) ERLPhase Phase = ERLPhase::KickOff;
	UPROPERTY(BlueprintReadOnly) float LastDefenseClock = 0.f;
	UPROPERTY(BlueprintReadOnly) float OutOfPlayClock = 0.f;
	UPROPERTY(BlueprintReadOnly) FString ToastText;
	UPROPERTY(BlueprintReadOnly) float ToastClock = 0.f;
	UPROPERTY(BlueprintReadOnly) int32 LastScoringTeam = -1;
	UPROPERTY(BlueprintReadOnly) float GoalFlash = 0.f;
	UPROPERTY(BlueprintReadOnly) ARLBall* Ball = nullptr;
	UPROPERTY(BlueprintReadOnly) ARLPitch* Pitch = nullptr;
	UPROPERTY(BlueprintReadOnly) TArray<ARLCharacter*> Players;
	UPROPERTY(BlueprintReadOnly) ARLCharacter* UserPlayer = nullptr;
	UPROPERTY() AActor* PropShowActor = nullptr;

	ARLCharacter* GetChaser(int32 Team) const;
	ARLCharacter* GetSupport(int32 Team) const;
	static FVector GoalCentre(int32 Team);
	float GetUserStamina() const;

private:
	void ScoreGoal(int32 Team);
	void ShowToast(const FString& Text, float Seconds = 2.5f);
	void ResetKickoff(int32 ConcedingTeam);
};
