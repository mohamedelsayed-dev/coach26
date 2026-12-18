#include "RLGameMode.h"
#include "Kismet/GameplayStatics.h"
#include "RLBall.h"
#include "RLCharacter.h"
#include "RLBroadcastCharacter.h"
#include "GameFramework/PlayerController.h"
#include "RLPitch.h"
#include "RLCameraPawn.h"
#include "RLHUD.h"
#include "Engine/World.h"
#include "Engine/StaticMeshActor.h"
#include "Components/StaticMeshComponent.h"
#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"

ARLGameMode::ARLGameMode()
{
	PrimaryActorTick.bCanEverTick = true;
	DefaultPawnClass = ARLCameraPawn::StaticClass();
	HUDClass = ARLHUD::StaticClass();
}


namespace RLSfx
{
	static USoundBase* Load(const TCHAR* Path)
	{
		return LoadObject<USoundBase>(nullptr, Path);
	}
	static void Play(AActor* Ctx, const TCHAR* Path, float Volume = 1.f)
	{
		if (USoundBase* S = Load(Path)) { UGameplayStatics::PlaySound2D(Ctx, S, Volume); }
	}
}

FVector ARLGameMode::GoalCentre(int32 Team)
{
	const float X = (Team == 0) ? ARLPitch::HalfLength : -ARLPitch::HalfLength;
	return FVector(X, 0.f, 60.f);
}

void ARLGameMode::BeginPlay()
{
	Super::BeginPlay();
	RLSfx::Play(this, TEXT("/Game/Audio/amb.amb"), 0.55f);
	UWorld* World = GetWorld();
	if (!World) { return; }

	FActorSpawnParameters Params;
	Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;

	float CmdMatchLen = 0.f;
	if (FParse::Value(FCommandLine::Get(), TEXT("matchlen="), CmdMatchLen) && CmdMatchLen > 5.f)
	{
		MatchLength = CmdMatchLen;
		MatchClock = CmdMatchLen;
	}
	if (FParse::Param(FCommandLine::Get(), TEXT("propshow")))
	{
		UStaticMesh* PropMesh = LoadObject<UStaticMesh>(nullptr, TEXT("/Game/Props/football/StaticMeshes/football.football"));
		if (PropMesh)
		{
			AStaticMeshActor* Show = World->SpawnActor<AStaticMeshActor>(FVector(0.f, 0.f, 110.f), FRotator::ZeroRotator, Params);
			if (Show)
			{
				UStaticMeshComponent* PC = Show->GetStaticMeshComponent();
				PC->SetStaticMesh(PropMesh);
				const FVector Sz = PropMesh->GetBoundingBox().GetSize();
				PC->SetWorldScale3D(FVector(200.f / FMath::Max(1.f, FMath::Max3(Sz.X, Sz.Y, Sz.Z))));
				PC->SetMobility(EComponentMobility::Movable);
				PropShowActor = Show;
			}
		}
	}
	Phase = ERLPhase::FirstHalf;
	Pitch = World->SpawnActor<ARLPitch>(FVector::ZeroVector, FRotator::ZeroRotator, Params);
	Ball = World->SpawnActor<ARLBall>(FVector(0.f, 0.f, 40.f), FRotator::ZeroRotator, Params);

	const float Formation[5][2] = {
		{ -1500.f, 0.f }, { -900.f, -520.f }, { -900.f, 520.f }, { -300.f, -260.f }, { -300.f, 260.f } };

	for (int32 Team = 0; Team < 2; ++Team)
	{
		for (int32 i = 0; i < 5; ++i)
		{
			const float Sign = (Team == 0) ? 1.f : -1.f;
			const FVector Home(Sign * Formation[i][0], Formation[i][1], 90.f);
			ARLCharacter* P = nullptr;
			if (Team == 0 && i == 3)
			{
				P = World->SpawnActor<ARLBroadcastCharacter>(Home + FVector(0.f, 0.f, 10.f), FRotator(0.f, 0.f, 0.f), Params);
			}
			else
			{
				P = World->SpawnActor<ARLCharacter>(Home + FVector(0.f, 0.f, 10.f), FRotator(0.f, Team == 0 ? 0.f : 180.f, 0.f), Params);
			}
			if (P)
			{
				P->Team = Team;
				P->ShirtNumber = 1 + i;
				P->HomePosition = Home;
				P->ApplyTeamColour();
				Players.Add(P);
				if (Team == 0 && i == 3) { UserPlayer = P; }
			}
		}
	}
	if (UserPlayer)
	{
		if (APlayerController* PC = GetWorld() ? GetWorld()->GetFirstPlayerController() : nullptr)
		{
			if (!FParse::Param(FCommandLine::Get(), TEXT("facecloseup"))) { PC->SetViewTargetWithBlend(UserPlayer, 0.f); }
		}
	}
}

ARLCharacter* ARLGameMode::GetChaser(int32 Team) const
{
	if (!Ball || Players.Num() == 0) { return nullptr; }
	const FVector BallLoc = Ball->GetActorLocation();
	ARLCharacter* Best = nullptr;
	float BestDist = TNumericLimits<float>::Max();
	for (ARLCharacter* P : Players)
	{
		if (!P || P->Team != Team) { continue; }
		const float D = FVector::Dist2D(P->GetActorLocation(), BallLoc);
		if (D < BestDist) { BestDist = D; Best = P; }
	}
	return Best;
}

ARLCharacter* ARLGameMode::GetSupport(int32 Team) const
{
	if (!Ball || Players.Num() == 0) { return nullptr; }
	const FVector BallLoc = Ball->GetActorLocation();
	ARLCharacter* Chaser = GetChaser(Team);
	ARLCharacter* Best = nullptr;
	float BestDist = TNumericLimits<float>::Max();
	for (ARLCharacter* P : Players)
	{
		if (!P || P->Team != Team || P == Chaser || P->ShirtNumber == 1) { continue; }
		const float D = FVector::Dist2D(P->GetActorLocation(), BallLoc);
		if (D < BestDist) { BestDist = D; Best = P; }
	}
	return Best;
}

float ARLGameMode::GetUserStamina() const
{
	return UserPlayer ? UserPlayer->Stamina : 1.f;
}

void ARLGameMode::ResetKickoff(int32 ConcedingTeam)
{
	RLSfx::Play(this, TEXT("/Game/Audio/whistle.whistle"), 0.8f);
	if (!Ball) { return; }
	Ball->ResetAt(FVector(0.f, 0.f, 40.f));
	for (ARLCharacter* P : Players)
	{
		if (!P) { continue; }
		P->SetActorLocation(P->HomePosition + FVector(0.f, 0.f, 10.f));
		P->Stamina = 1.f;
	}
}

void ARLGameMode::ShowToast(const FString& Text, float Seconds)
{
	ToastText = Text;
	ToastClock = Seconds;
}

void ARLGameMode::ScoreGoal(int32 Team)
{
	RLSfx::Play(this, TEXT("/Game/Audio/roar.roar"), 1.0f);
	RLSfx::Play(this, TEXT("/Game/Audio/net.net"), 0.9f);
	if (Team == 0) { ++HomeScore; } else { ++AwayScore; }
	LastScoringTeam = Team;
	GoalFlash = 1.f;
	ShowToast(Team == 0 ? TEXT("GOAL  -  HOME") : TEXT("GOAL  -  AWAY"), 3.f);
	ResetKickoff(Team == 0 ? 1 : 0);
	if (Phase == ERLPhase::LastDefense)
	{
		Phase = ERLPhase::FullTime;
		bMatchOver = true;
		ShowToast(TEXT("FULL TIME"), 5.f);
	}
}

void ARLGameMode::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);

	if (PropShowActor) { PropShowActor->AddActorLocalRotation(FRotator(0.f, DeltaSeconds * 40.f, 0.f)); }
	if (GoalFlash > 0.f) { GoalFlash = FMath::Max(0.f, GoalFlash - DeltaSeconds * 0.35f); }

	if (ToastClock > 0.f) { ToastClock = FMath::Max(0.f, ToastClock - DeltaSeconds); }


	if (bMatchOver || !Ball) { return; }

	if (Phase == ERLPhase::FirstHalf)
	{
		MatchClock = FMath::Max(0.f, MatchClock - DeltaSeconds);
		if (MatchClock <= 0.f)
		{
			Phase = ERLPhase::LastDefense;
			LastDefenseClock = 15.f;
			ShowToast(TEXT("LAST DEFENSE"), 3.f);
		}
	}
	else if (Phase == ERLPhase::LastDefense)
	{
		LastDefenseClock = FMath::Max(0.f, LastDefenseClock - DeltaSeconds);
		if (LastDefenseClock <= 0.f)
		{
			Phase = ERLPhase::FullTime;
			bMatchOver = true;
			ShowToast(TEXT("FULL TIME"), 5.f);
		}
	}

	const FVector B = Ball->GetActorLocation();
	if (B.Z < ARLPitch::GoalHeight && FMath::Abs(B.Y) < ARLPitch::GoalHalfWidth)
	{
		if (B.X > ARLPitch::HalfLength) { ScoreGoal(0); return; }
		if (B.X < -ARLPitch::HalfLength) { ScoreGoal(1); return; }
	}

	const bool bOut = FMath::Abs(B.Y) > ARLPitch::HalfWidth + 40.f
		|| FMath::Abs(B.X) > ARLPitch::HalfLength + 400.f
		|| B.Z > 400.f || B.Z < -200.f;
	if (bOut)
	{
		OutOfPlayClock += DeltaSeconds;
		if (OutOfPlayClock > 0.8f)
		{
			OutOfPlayClock = 0.f;
			ResetKickoff(-1);
			ShowToast(TEXT("RESTART"), 1.5f);
		}
	}
	else
	{
		OutOfPlayClock = 0.f;
	}
}
