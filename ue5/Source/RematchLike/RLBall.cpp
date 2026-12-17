#include "RLBall.h"
#include "Components/StaticMeshComponent.h"
#include "UObject/ConstructorHelpers.h"

ARLBall::ARLBall()
{
	PrimaryActorTick.bCanEverTick = false;
	Mesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Mesh"));
	RootComponent = Mesh;
	static ConstructorHelpers::FObjectFinder<UStaticMesh> SphereMesh(TEXT("/Engine/BasicShapes/Sphere.Sphere"));
	if (SphereMesh.Succeeded()) { Mesh->SetStaticMesh(SphereMesh.Object); }
	Mesh->SetRelativeScale3D(FVector(0.22f));
	Mesh->SetCollisionProfileName(TEXT("PhysicsActor"));
	Mesh->SetSimulatePhysics(true);
	Mesh->SetLinearDamping(0.25f);
	Mesh->SetAngularDamping(0.4f);
	Mesh->SetMassOverrideInKg(NAME_None, 0.43f, true);
	Mesh->SetCastShadow(true);
}

void ARLBall::BeginPlay()
{
	Super::BeginPlay();
	if (Mesh)
	{
		UStaticMesh* Custom = LoadObject<UStaticMesh>(nullptr, TEXT("/Game/Props/football.football"));
		if (Custom)
		{
			Mesh->SetStaticMesh(Custom);
			Mesh->SetRelativeScale3D(FVector(1.f));
			UE_LOG(LogTemp, Warning, TEXT("RLBALL generated mesh bounds=%s"), *Custom->GetBoundingBox().GetSize().ToCompactString());
		}
		Mesh->SetSimulatePhysics(true);
		Mesh->SetPhysicsLinearVelocity(FVector::ZeroVector);
		Mesh->SetPhysicsAngularVelocityInDegrees(FVector::ZeroVector);
		UE_LOG(LogTemp, Warning, TEXT("RLBALL simulating=%d mass=%.2f"), Mesh->IsSimulatingPhysics() ? 1 : 0, Mesh->GetMass());
	}
}

void ARLBall::Kick(const FVector& Impulse)
{
	if (Mesh->IsSimulatingPhysics())
	{
		Mesh->AddImpulse(Impulse, NAME_None, false);
	}
}

void ARLBall::ResetAt(const FVector& Loc)
{
	Mesh->SetSimulatePhysics(false);
	SetActorLocation(Loc + FVector(0.f, 0.f, 60.f));
	Mesh->SetSimulatePhysics(true);
	Mesh->SetPhysicsLinearVelocity(FVector::ZeroVector);
	Mesh->SetPhysicsAngularVelocityInDegrees(FVector::ZeroVector);
}
