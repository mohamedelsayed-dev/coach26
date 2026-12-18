#include "RLCameraPawn.h"
#include "RLGameMode.h"
#include "RLBall.h"
#include "RLCharacter.h"
#include "Camera/CameraComponent.h"
#include "Components/SceneComponent.h"
#include "Kismet/GameplayStatics.h"

ARLCameraPawn::ARLCameraPawn()
{
	PrimaryActorTick.bCanEverTick = true;
	Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	RootComponent = Root;

	if (FParse::Param(FCommandLine::Get(), TEXT("facecloseup")))
	{
		FollowDistance = 170.f; FollowHeight = 172.f; PitchDegrees = 0.f; YawOffsetDegrees = 180.f; FovDegrees = 40.f;
		bUseControllerRotationYaw = false; bUseControllerRotationPitch = false; bUseControllerRotationRoll = false;
	}
	Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
	Camera->SetupAttachment(Root);
	Camera->SetRelativeLocation(FVector(-FollowDistance, 0.f, 0.f));
	Camera->SetRelativeRotation(FRotator(PitchDegrees, YawOffsetDegrees, 0.f));
	Camera->SetFieldOfView(FovDegrees);
	Camera->bUsePawnControlRotation = false;

	AutoPossessAI = EAutoPossessAI::Disabled;
}

void ARLCameraPawn::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);

	ARLGameMode* GM = Cast<ARLGameMode>(UGameplayStatics::GetGameMode(this));
	if (!GM) { return; }

	FVector Focus = FVector::ZeroVector;
	if (GM->UserPlayer)
	{
		Focus = GM->UserPlayer->GetActorLocation();
	}
	else if (GM->Ball)
	{
		Focus = GM->Ball->GetActorLocation();
	}
	else
	{
		return;
	}

	if (FParse::Param(FCommandLine::Get(), TEXT("facecloseup"))) // FACECU_BRANCH
	{
		const FVector Head = Focus + FVector(0.f, 0.f, 172.f);
		const FVector CamLoc = Head + FVector(95.f, 0.f, 2.f);
		SetActorLocation(CamLoc);
		SetActorRotation((Head - CamLoc).Rotation());
		if (Camera)
		{
			Camera->SetWorldLocation(CamLoc);
			Camera->SetWorldRotation((Head - CamLoc).Rotation());
			Camera->SetFieldOfView(32.f);
		}
		static float LastLog = 0.f;
		if (GetWorld() && GetWorld()->GetTimeSeconds() - LastLog > 3.f)
		{
			LastLog = GetWorld()->GetTimeSeconds();
			APlayerController* PCx = GetWorld()->GetFirstPlayerController();
			UE_LOG(LogTemp, Warning, TEXT("FACECU focus=%s cam=%s pawnloc=%s pawnrot=%s camworld=%s viewtarget=%s"),
				*Focus.ToString(), *CamLoc.ToString(), *GetActorLocation().ToString(), *GetActorRotation().ToString(),
				Camera ? *Camera->GetComponentLocation().ToString() : TEXT("nocam"),
				(PCx && PCx->GetViewTarget()) ? *PCx->GetViewTarget()->GetName() : TEXT("novt"));
		}
		return;
	}

	const FVector Desired(Focus.X - FollowDistance, Focus.Y, FollowHeight);
	FVector Current = GetActorLocation();
	if (Current.IsNearlyZero()) { Current = Desired; }
	SetActorLocation(FMath::VInterpTo(Current, Desired, DeltaSeconds, FollowSpeed));

	if (Camera)
	{
		Camera->SetRelativeLocation(FVector::ZeroVector);
		Camera->SetRelativeRotation(FRotator(PitchDegrees, YawOffsetDegrees, 0.f));
		Camera->SetFieldOfView(FovDegrees);
	}
}
