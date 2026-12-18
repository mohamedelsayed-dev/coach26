#include "RLBall.h"
#include "Kismet/GameplayStatics.h"
#include "Components/StaticMeshComponent.h"
#include "UObject/ConstructorHelpers.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Misc/CommandLine.h"
#include "Misc/Parse.h"

ARLBall::ARLBall()
{
	PrimaryActorTick.bCanEverTick = false;
	Ball = CreateDefaultSubobject<USphereComponent>(TEXT("Ball"));
	Ball->InitSphereRadius(11.f);
	if (!HasAnyFlags(RF_ClassDefaultObject)) { Ball->SetCollisionProfileName(TEXT("PhysicsActor")); }
	// physics is enabled in BeginPlay: SetSimulatePhysics during CDO construction trips FBodyInstance::GetSimplePhysicalMaterial (GEngine not initialized) and fails the Android cook
	Ball->SetLinearDamping(0.25f);
	Ball->SetAngularDamping(0.4f);
	// mass override moved to BeginPlay: touching the body instance during CDO construction fails the Android cook
	RootComponent = Ball;

	Mesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Mesh"));
	Mesh->SetupAttachment(Ball);
	Mesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	static ConstructorHelpers::FObjectFinder<UStaticMesh> SphereMesh(TEXT("/Engine/BasicShapes/Sphere.Sphere"));
	if (SphereMesh.Succeeded()) { Mesh->SetStaticMesh(SphereMesh.Object); }
	Mesh->SetRelativeScale3D(FVector(0.22f));
	Mesh->SetCastShadow(true);

	// classic panelled football: white shell with dark patches so it reads at 22 cm
	if (SphereMesh.Succeeded())
	{
		const int32 NumPatches = 12;
		for (int32 i = 0; i < NumPatches; ++i)
		{
			const float Phi = FMath::Acos(1.f - 2.f * (i + 0.5f) / (float)NumPatches);
			const float Theta = PI * (1.f + FMath::Sqrt(5.f)) * (float)i;
			const FVector Dir(FMath::Sin(Phi) * FMath::Cos(Theta), FMath::Sin(Phi) * FMath::Sin(Theta), FMath::Cos(Phi));
			UStaticMeshComponent* Patch = CreateDefaultSubobject<UStaticMeshComponent>(*FString::Printf(TEXT("Patch%d"), i));
			Patch->SetupAttachment(Ball);
			Patch->SetStaticMesh(SphereMesh.Object);
			Patch->SetRelativeLocation(Dir * 9.4f);
			Patch->SetRelativeScale3D(FVector(0.058f));
			Patch->SetCollisionEnabled(ECollisionEnabled::NoCollision);
			Patch->SetCastShadow(false);
			Patches.Add(Patch);
		}
	}
}

void ARLBall::BeginPlay()
{
	Super::BeginPlay();

	UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	auto Paint = [Base](UStaticMeshComponent* Comp, const FLinearColor& Colour)
	{
		if (!Comp || !Base) { return; }
		UMaterialInstanceDynamic* Mid = UMaterialInstanceDynamic::Create(Base, Comp);
		Mid->SetVectorParameterValue(TEXT("Color"), Colour);
		Comp->SetMaterial(0, Mid);
	};
	Paint(Mesh, FLinearColor(0.93f, 0.93f, 0.90f));
	for (UStaticMeshComponent* Patch : Patches) { Paint(Patch, FLinearColor(0.07f, 0.07f, 0.09f)); }

	if (Mesh && FParse::Param(FCommandLine::Get(), TEXT("triposrball")))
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
		Ball->SetMassOverrideInKg(NAME_None, 0.43f, true);
		Ball->SetSimulatePhysics(true);
		Ball->SetPhysicsLinearVelocity(FVector::ZeroVector);
		Ball->SetPhysicsAngularVelocityInDegrees(FVector::ZeroVector);
	}
}

void ARLBall::Kick(const FVector& Impulse)
{
	if (USoundBase* S = LoadObject<USoundBase>(nullptr, TEXT("/Game/Audio/kick.kick"))) { UGameplayStatics::PlaySound2D(this, S, 0.9f); }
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
