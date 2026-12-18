#include "CrowdSpawner.h"

#include "Animation/AnimationAsset.h"
#include "Components/SceneComponent.h"
#include "Materials/MaterialInterface.h"
#include "Components/SkeletalMeshComponent.h"

ACrowdSpawner::ACrowdSpawner()
{
	PrimaryActorTick.bCanEverTick = false;

	USceneComponent* SceneRoot = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	SetRootComponent(SceneRoot);
}

void ACrowdSpawner::OnConstruction(const FTransform& Transform)
{
	Super::OnConstruction(Transform);
	RebuildCrowd();
}

void ACrowdSpawner::RebuildCrowd()
{
	for (USkeletalMeshComponent* Component : SpawnedSpectators)
	{
		if (IsValid(Component))
		{
			Component->DestroyComponent();
		}
	}
	SpawnedSpectators.Reset();

	if (!SpectatorMesh || Rows <= 0 || SeatsPerRow <= 0)
	{
		return;
	}

	FRandomStream Random(RandomSeed);
	const int32 Count = Rows * SeatsPerRow;
	SpawnedSpectators.Reserve(Count);

	for (int32 Row = 0; Row < Rows; ++Row)
	{
		for (int32 Seat = 0; Seat < SeatsPerRow; ++Seat)
		{
			const int32 Index = Row * SeatsPerRow + Seat;

			USkeletalMeshComponent* Component =
				NewObject<USkeletalMeshComponent>(this, *FString::Printf(TEXT("Spectator_%02d"), Index));

			if (!Component)
			{
				continue;
			}

			AddInstanceComponent(Component);
			Component->SetupAttachment(GetRootComponent());
			Component->SetSkeletalMesh(SpectatorMesh);
			Component->SetCollisionEnabled(ECollisionEnabled::NoCollision);
			Component->SetGenerateOverlapEvents(false);
			Component->SetCanEverAffectNavigation(false);
			Component->SetCastShadow(false);

			const float CenteredSeat = static_cast<float>(Seat) -
				(static_cast<float>(SeatsPerRow) - 1.0f) * 0.5f;

			const FVector LocalLocation =
				FirstRowLocation +
				FVector(static_cast<float>(Row) * RowDepth,
						CenteredSeat * SeatSpacing,
						static_cast<float>(Row) * RowRise);

			const float UniformScale = Random.FRandRange(ScaleMinimum, ScaleMaximum);
			const FRotator LocalRotation(0.0f, 180.0f, 0.0f);

			Component->SetRelativeLocationAndRotation(LocalLocation, LocalRotation);
			Component->SetRelativeScale3D(FVector(UniformScale));

			UMaterialInterface* ChosenMaterial =
				(Index % 2 == 0) ? MaterialVariantA.Get() : MaterialVariantB.Get();

			if (ChosenMaterial)
			{
				const int32 NumMaterials = FMath::Max(1, Component->GetNumMaterials());
				for (int32 MaterialIndex = 0; MaterialIndex < NumMaterials; ++MaterialIndex)
				{
					Component->SetMaterial(MaterialIndex, ChosenMaterial);
					Component->CreateAndSetMaterialInstanceDynamic(MaterialIndex);
				}
			}

			if (IdleAnimation)
			{
				Component->PlayAnimation(IdleAnimation, true);

				const float AnimationLength = IdleAnimation->GetPlayLength();
				if (AnimationLength > 0.0f)
				{
					Component->SetPosition(Random.FRandRange(0.0f, AnimationLength), false);
				}

				Component->SetPlayRate(Random.FRandRange(0.95f, 1.05f));
			}

			Component->RegisterComponent();
			SpawnedSpectators.Add(Component);
		}
	}
}
