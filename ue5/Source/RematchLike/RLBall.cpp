#include "RLBall.h"
#include "Components/StaticMeshComponent.h"
#include "UObject/ConstructorHelpers.h"

ARLBall::ARLBall()
{
	PrimaryActorTick.bCanEverTick = false;
	Ball = CreateDefaultSubobject<USphereComponent>(TEXT("Ball"));
	Ball->InitSphereRadius(11.f);
	Ball->SetCollisionProfileName(TEXT("PhysicsActor"));
	Ball->SetSimulatePhysics(true);
	Ball->SetLinearDamping(0.25f);
	Ball->SetAngularDamping(0.4f);
	Ball->SetMassOverrideInKg(NAME_None, 0.43f, true);
	RootComponent = Ball;

	Mesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Mesh"));
	Mesh->SetupAttachment(Ball);
	Mesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	static ConstructorHelpers::FObjectFinder<UStaticMesh> SphereMesh(TEXT("/Engine/BasicShapes/Sphere.Sphere"));
	if (SphereMesh.Succeeded()) { Mesh->SetStaticMesh(SphereMesh.Object); }
	Mesh->SetRelativeScale3D(FVector(0.22f));
	Mesh->SetCastShadow(true);
}

void ARLBall::BeginPlay()
{
	Super::BeginPlay();
	if (Mesh)
	{
		UStaticMesh* Custom = LoadObject<UStaticMesh>(nullptr, TEXT("/Game/Props/football/StaticMeshes/football.football"));
		if (Custom)
		{
			Mesh->SetStaticMesh(Custom);
			const FVector Sz = Custom->GetBoundingBox().GetSize();
			const float MaxDim = FMath::Max3(Sz.X, Sz.Y, Sz.Z);
			if (MaxDim > 1.f) { Mesh->SetRelativeScale3D(FVector(22.f / MaxDim)); }
			UE_LOG(LogTemp, Warning, TEXT("RLBALL generated mesh bounds=%s"), *Custom->GetBoundingBox().GetSize().ToCompactString());
		}
	}
	if (Ball)
	{
		Ball->SetSimulatePhysics(true);
		Ball->SetPhysicsLinearVelocity(FVector::ZeroVector);
		Ball->SetPhysicsAngularVelocityInDegrees(FVector::ZeroVector);
	}
}

void ARLBall::Kick(const FVector& Impulse)
{
	if (Ball && Ball->IsSimulatingPhysics())
	{
		Ball->AddImpulse(Impulse, NAME_None, false);
	}
}

void ARLBall::ResetAt(const FVector& Loc)
{
	if (!Ball) { return; }
	Ball->SetSimulatePhysics(false);
	SetActorLocation(Loc + FVector(0.f, 0.f, 60.f));
	Ball->SetSimulatePhysics(true);
	Ball->SetPhysicsLinearVelocity(FVector::ZeroVector);
	Ball->SetPhysicsAngularVelocityInDegrees(FVector::ZeroVector);
}
