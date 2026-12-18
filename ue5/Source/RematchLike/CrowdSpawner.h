#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "CrowdSpawner.generated.h"

class UAnimationAsset;
class USkeletalMesh;
class USkeletalMeshComponent;
class UMaterialInterface;

UCLASS()
class REMATCHLIKE_API ACrowdSpawner : public AActor
{
	GENERATED_BODY()

public:
	ACrowdSpawner();

	virtual void OnConstruction(const FTransform& Transform) override;

	// call after setting the properties from code
	void BuildCrowd() { RebuildCrowd(); }

	UPROPERTY(EditAnywhere, Category = "Crowd")
	TObjectPtr<USkeletalMesh> SpectatorMesh = nullptr;

	UPROPERTY(EditAnywhere, Category = "Crowd")
	TObjectPtr<UAnimationAsset> IdleAnimation = nullptr;

	UPROPERTY(EditAnywhere, Category = "Crowd|Materials")
	TObjectPtr<UMaterialInterface> MaterialVariantA = nullptr;

	UPROPERTY(EditAnywhere, Category = "Crowd|Materials")
	TObjectPtr<UMaterialInterface> MaterialVariantB = nullptr;

	UPROPERTY(EditAnywhere, Category = "Crowd|Layout", meta = (ClampMin = "1"))
	int32 Rows = 6;

	UPROPERTY(EditAnywhere, Category = "Crowd|Layout", meta = (ClampMin = "1"))
	int32 SeatsPerRow = 8;

	UPROPERTY(EditAnywhere, Category = "Crowd|Layout")
	FVector FirstRowLocation = FVector::ZeroVector;

	UPROPERTY(EditAnywhere, Category = "Crowd|Layout")
	float RowDepth = 110.0f;

	UPROPERTY(EditAnywhere, Category = "Crowd|Layout")
	float RowRise = 25.0f;

	UPROPERTY(EditAnywhere, Category = "Crowd|Layout")
	float SeatSpacing = 85.0f;

	UPROPERTY(EditAnywhere, Category = "Crowd|Layout")
	float ScaleMinimum = 0.92f;

	UPROPERTY(EditAnywhere, Category = "Crowd|Layout")
	float ScaleMaximum = 1.08f;

	UPROPERTY(EditAnywhere, Category = "Crowd|Layout")
	int32 RandomSeed = 12345;

private:
	UPROPERTY(VisibleInstanceOnly, Category = "Crowd")
	TArray<TObjectPtr<USkeletalMeshComponent>> SpawnedSpectators;

	void RebuildCrowd();
};
