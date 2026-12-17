#include "RLCharacter.h"
#include "RLGameMode.h"
#include "RLBall.h"
#include "RLPitch.h"
#include "AIController.h"
#include "Components/CapsuleComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Components/SceneComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/Controller.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "UObject/ConstructorHelpers.h"
#include "Kismet/GameplayStatics.h"

namespace
{
	UStaticMeshComponent* MakePart(AActor* Owner, USceneComponent* Parent, const TCHAR* Name,
		UStaticMesh* Mesh, const FVector& Loc, const FVector& Size, USceneComponent** Out = nullptr)
	{
		UStaticMeshComponent* Comp = Owner->CreateDefaultSubobject<UStaticMeshComponent>(Name);
		Comp->SetupAttachment(Parent);
		if (Mesh) { Comp->SetStaticMesh(Mesh); }
		Comp->SetRelativeLocation(Loc);
		// engine primitives are 100 uu across, so scale is size in cm / 100
		Comp->SetRelativeScale3D(Size / 100.f);
		Comp->SetCollisionEnabled(ECollisionEnabled::NoCollision);
		Comp->SetCastShadow(true);
		if (Out) { *Out = Comp; }
		return Comp;
	}
}

ARLCharacter::ARLCharacter()
{
	PrimaryActorTick.bCanEverTick = true;
	GetCapsuleComponent()->InitCapsuleSize(30.f, 88.f);

	static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeMesh(TEXT("/Engine/BasicShapes/Cube.Cube"));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> SphereMesh(TEXT("/Engine/BasicShapes/Sphere.Sphere"));
	UStaticMesh* Cube = CubeMesh.Succeeded() ? CubeMesh.Object : nullptr;
	UStaticMesh* Sphere = SphereMesh.Succeeded() ? SphereMesh.Object : nullptr;

	USceneComponent* Cap = GetCapsuleComponent();

	// legs pivot at the hip so a rotation reads as a stride
	LegLPivot = CreateDefaultSubobject<USceneComponent>(TEXT("LegLPivot"));
	LegLPivot->SetupAttachment(Cap);
	LegLPivot->SetRelativeLocation(FVector(0.f, -11.f, -34.f));
	LegLMesh = MakePart(this, LegLPivot, TEXT("LegL"), Cube, FVector(0.f, 0.f, -27.f), FVector(17.f, 19.f, 54.f));

	LegRPivot = CreateDefaultSubobject<USceneComponent>(TEXT("LegRPivot"));
	LegRPivot->SetupAttachment(Cap);
	LegRPivot->SetRelativeLocation(FVector(0.f, 11.f, -34.f));
	LegRMesh = MakePart(this, LegRPivot, TEXT("LegR"), Cube, FVector(0.f, 0.f, -27.f), FVector(17.f, 19.f, 54.f));

	// sock and boot on the lower leg so the leg is not one solid block
	SockLMesh = MakePart(this, LegLPivot, TEXT("SockL"), Cube, FVector(0.f, 0.f, -40.f), FVector(16.5f, 18.5f, 24.f));
	BootLMesh = MakePart(this, LegLPivot, TEXT("BootL"), Cube, FVector(4.f, 0.f, -52.f), FVector(24.f, 17.f, 9.f));
	SockRMesh = MakePart(this, LegRPivot, TEXT("SockR"), Cube, FVector(0.f, 0.f, -40.f), FVector(16.5f, 18.5f, 24.f));
	BootRMesh = MakePart(this, LegRPivot, TEXT("BootR"), Cube, FVector(4.f, 0.f, -52.f), FVector(24.f, 17.f, 9.f));

	ShortsMesh = MakePart(this, Cap, TEXT("Shorts"), Cube, FVector(0.f, 0.f, -22.f), FVector(40.f, 30.f, 26.f));
	TorsoMesh = MakePart(this, Cap, TEXT("Torso"), Cube, FVector(0.f, 0.f, 22.f), FVector(42.f, 26.f, 60.f));

	ArmLPivot = CreateDefaultSubobject<USceneComponent>(TEXT("ArmLPivot"));
	ArmLPivot->SetupAttachment(Cap);
	ArmLPivot->SetRelativeLocation(FVector(0.f, -25.f, 46.f));
	ArmLMesh = MakePart(this, ArmLPivot, TEXT("ArmL"), Cube, FVector(0.f, 0.f, -21.f), FVector(13.f, 13.f, 44.f));

	ArmRPivot = CreateDefaultSubobject<USceneComponent>(TEXT("ArmRPivot"));
	ArmRPivot->SetupAttachment(Cap);
	ArmRPivot->SetRelativeLocation(FVector(0.f, 25.f, 46.f));
	ArmRMesh = MakePart(this, ArmRPivot, TEXT("ArmR"), Cube, FVector(0.f, 0.f, -21.f), FVector(13.f, 13.f, 44.f));

	HeadMesh = MakePart(this, Cap, TEXT("Head"), Sphere, FVector(0.f, 0.f, 64.f), FVector(28.f, 28.f, 30.f));
	HairMesh = MakePart(this, Cap, TEXT("Hair"), Sphere, FVector(0.f, 0.f, 73.f), FVector(27.f, 27.f, 17.f));

	bUseControllerRotationYaw = false;
	GetCharacterMovement()->bOrientRotationToMovement = true;
	GetCharacterMovement()->RotationRate = FRotator(0.f, 640.f, 0.f);
	GetCharacterMovement()->MaxWalkSpeed = 720.f;
	GetCharacterMovement()->BrakingDecelerationWalking = 2400.f;

	AIControllerClass = AAIController::StaticClass();
	AutoPossessAI = EAutoPossessAI::PlacedInWorldOrSpawned;
}

void ARLCharacter::ApplyTeamColour()
{
	UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	if (!Base) { return; }

	auto Paint = [Base, this](UStaticMeshComponent* Comp, const FLinearColor& Colour)
	{
		if (!Comp) { return; }
		UMaterialInstanceDynamic* Mid = UMaterialInstanceDynamic::Create(Base, this);
		Mid->SetVectorParameterValue(TEXT("Color"), Colour);
		Comp->SetMaterial(0, Mid);
	};

	const FLinearColor Kit = (Team == 0) ? FLinearColor(0.98f, 0.33f, 0.10f) : FLinearColor(0.06f, 0.55f, 0.86f);
	const FLinearColor Shorts = (Team == 0) ? FLinearColor(0.10f, 0.09f, 0.13f) : FLinearColor(0.92f, 0.94f, 0.97f);
	const FLinearColor Sock = (Team == 0) ? FLinearColor(0.10f, 0.09f, 0.13f) : FLinearColor(0.06f, 0.32f, 0.52f);
	const FLinearColor Skin(0.80f, 0.58f, 0.42f);
	const FLinearColor Hair(0.10f, 0.07f, 0.06f);

	Paint(TorsoMesh, Kit);
	Paint(ShortsMesh, Shorts);
	Paint(LegLMesh, Skin);
	Paint(LegRMesh, Skin);
	Paint(SockLMesh, Sock);
	Paint(SockRMesh, Sock);
	Paint(BootLMesh, FLinearColor(0.05f, 0.05f, 0.06f));
	Paint(BootRMesh, FLinearColor(0.05f, 0.05f, 0.06f));
	Paint(ArmLMesh, Skin);
	Paint(ArmRMesh, Skin);
	Paint(HeadMesh, Skin);
	Paint(HairMesh, Hair);
}

void ARLCharacter::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);

	const float Speed = GetVelocity().Size2D();
	StridePhase += DeltaSeconds * (2.0f + Speed / 90.f) * (Speed > 20.f ? 1.f : 0.f);
	const float Swing = (Speed > 20.f) ? FMath::Sin(StridePhase) * FMath::Clamp(Speed / 700.f, 0.f, 1.f) * 42.f : 0.f;

	if (LegLPivot) { LegLPivot->SetRelativeRotation(FRotator(Swing, 0.f, 0.f)); }
	if (LegRPivot) { LegRPivot->SetRelativeRotation(FRotator(-Swing, 0.f, 0.f)); }
	if (ArmLPivot) { ArmLPivot->SetRelativeRotation(FRotator(-Swing * 0.75f, 0.f, 0.f)); }
	if (ArmRPivot) { ArmRPivot->SetRelativeRotation(FRotator(Swing * 0.75f, 0.f, 0.f)); }
	if (TorsoMesh) { TorsoMesh->SetRelativeRotation(FRotator(0.f, 0.f, FMath::Sin(StridePhase) * 2.5f)); }

	ARLGameMode* GM = Cast<ARLGameMode>(UGameplayStatics::GetGameMode(this));
	if (!GM || !GM->Ball || GM->bMatchOver) { return; }

	const FVector BallLoc = GM->Ball->GetActorLocation();
	const bool bKeeper = (ShirtNumber == 1);
	const bool bChaser = (GM->GetChaser(Team) == this);
	const bool bSupport = (GM->GetSupport(Team) == this);

	FVector Target = HomePosition;
	if (bKeeper)
	{
		const float OwnGoalX = (Team == 0) ? -ARLPitch::HalfLength + 120.f : ARLPitch::HalfLength - 120.f;
		Target = FVector(OwnGoalX, FMath::Clamp(BallLoc.Y * 0.55f, -220.f, 220.f), HomePosition.Z);
	}
	else if (bChaser)
	{
		Target = BallLoc;
	}
	else if (bSupport)
	{
		const float DirS = (Team == 0) ? 1.f : -1.f;
		Target = FVector(BallLoc.X - DirS * 420.f, BallLoc.Y + 180.f, HomePosition.Z);
	}
	else
	{
		const float DirP = (Team == 0) ? 1.f : -1.f;
		const float Push = FMath::Clamp((BallLoc.X * DirP) * 0.28f, -260.f, 520.f);
		Target = FVector(HomePosition.X + DirP * Push, FMath::Lerp(HomePosition.Y, BallLoc.Y, 0.35f), HomePosition.Z);
	}

	FVector Dir = Target - GetActorLocation();
	Dir.Z = 0.f;
	{
		const float BallDist = FVector::Dist2D(GetActorLocation(), BallLoc);
		KickCooldown = FMath::Max(0.f, KickCooldown - DeltaSeconds);
		const float BallSpeed = GM->Ball->Mesh ? GM->Ball->Mesh->GetPhysicsLinearVelocity().Size() : 0.f;
		if (BallDist < 130.f && KickCooldown <= 0.f && BallSpeed < 900.f)
		{
			KickCooldown = 0.55f;
			const FVector GoalCentre = ARLGameMode::GoalCentre(Team == 0 ? 1 : 0);
			FVector ToGoal = (GoalCentre - BallLoc).GetSafeNormal();
			ToGoal.Z = 0.f;
			const float Mass = GM->Ball->Mesh ? GM->Ball->Mesh->GetMass() : 0.43f;
			GM->Ball->Kick(ToGoal * (Mass * 1250.f) + FVector(0.f, 0.f, Mass * 260.f));
			Stamina = FMath::Max(0.15f, Stamina - 0.05f);
		}
	}
}
