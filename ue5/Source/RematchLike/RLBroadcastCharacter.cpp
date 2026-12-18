#include "RLBroadcastCharacter.h"
#include "Camera/CameraComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "RLBall.h"
#include "Engine/World.h"
#include "EngineUtils.h"

ARLBroadcastCharacter::ARLBroadcastCharacter()
{
	PrimaryActorTick.bCanEverTick = true;

	CameraBoom = CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));
	CameraBoom->SetupAttachment(GetRootComponent());
	CameraBoom->TargetArmLength = DesiredArmLength;
	CameraBoom->TargetOffset = FVector(0.0f, 0.0f, 120.0f);
	CameraBoom->bUsePawnControlRotation = false;
	CameraBoom->SetUsingAbsoluteRotation(true);
	CameraBoom->bEnableCameraLag = true;
	CameraBoom->CameraLagSpeed = 10.0f;
	CameraBoom->CameraLagMaxDistance = 35.0f;
	CameraBoom->bUseCameraLagSubstepping = true;
	CameraBoom->bEnableCameraRotationLag = false;

	FollowCamera = CreateDefaultSubobject<UCameraComponent>(TEXT("FollowCamera"));
	FollowCamera->SetupAttachment(CameraBoom, USpringArmComponent::SocketName);
	FollowCamera->bUsePawnControlRotation = false;
	FollowCamera->FieldOfView = 90.0f;
}

void ARLBroadcastCharacter::BeginPlay()
{
	Super::BeginPlay();
	FindTrackedBall();
}

void ARLBroadcastCharacter::FindTrackedBall()
{
	TrackedBall.Reset();
	UWorld* World = GetWorld();
	if (World == nullptr) { return; }
	TActorIterator<ARLBall> It(World);
	if (It) { TrackedBall = *It; }
}

void ARLBroadcastCharacter::Tick(const float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);

	if (CameraBoom == nullptr) { return; }

	if (!TrackedBall.IsValid())
	{
		BallSearchCountdown -= DeltaSeconds;
		if (BallSearchCountdown <= 0.0f)
		{
			FindTrackedBall();
			BallSearchCountdown = 0.5f;
		}
	}

	const FVector Heading = TrackedBall.IsValid()
		? (TrackedBall->GetActorLocation() - GetActorLocation())
		: GetActorForwardVector();

	const FVector FlatHeading(Heading.X, Heading.Y, 0.0f);
	const float DesiredYaw = FlatHeading.IsNearlyZero()
		? GetActorRotation().Yaw
		: FlatHeading.Rotation().Yaw;

	const FRotator DesiredRotation(FollowPitch, DesiredYaw, 0.0f);
	const FRotator SmoothedRotation = FMath::RInterpTo(
		CameraBoom->GetComponentRotation(), DesiredRotation, DeltaSeconds, RotationInterpSpeed);

	CameraBoom->SetWorldRotation(SmoothedRotation);
	CameraBoom->TargetArmLength = FMath::FInterpTo(
		CameraBoom->TargetArmLength, DesiredArmLength, DeltaSeconds, ArmLengthInterpSpeed);
}
