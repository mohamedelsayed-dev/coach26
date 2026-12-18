#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "RLPitch.generated.h"

UCLASS()
class ARLPitch : public AActor
{
	GENERATED_BODY()
public:
	ARLPitch();
	virtual void BeginPlay() override;

	static constexpr float HalfLength = 2100.f;
	static constexpr float HalfWidth = 1400.f;
	static constexpr float GoalHalfWidth = 320.f;
	static constexpr float GoalHeight = 220.f;

private:
	UPROPERTY() USceneComponent* Root;
	UStaticMesh* CubeMesh = nullptr;
	UStaticMesh* CylMesh = nullptr;
	UMaterialInterface* BaseMat = nullptr;
	TArray<UMaterialInterface*> ColourMats;
	UPROPERTY() TArray<UInstancedStaticMeshComponent*> CrowdGroups;
	UPROPERTY() UInstancedStaticMeshComponent* CrowdHeadGroup = nullptr;
	UPROPERTY() TArray<class USkeletalMeshComponent*> Spectators;

	UMaterialInterface* MatFor(const FLinearColor& Colour);
	UStaticMeshComponent* AddBox(const FVector& Centre, const FVector& Size, const FLinearColor& Colour, bool bCollide, bool bVisible);
	UStaticMeshComponent* AddBoardBox(const FVector& Centre, const FVector& Size, int32 TexIndex);
	UStaticMeshComponent* AddCyl(const FVector& Centre, float Radius, float Height, const FLinearColor& Colour);
	void AddLine(const FVector& A, const FVector& B, float Thickness, const FLinearColor& Colour);
	void AddCircle(const FVector& Centre, float Radius, int32 Segments, float Thickness, const FLinearColor& Colour);
	UInstancedStaticMeshComponent* MakeCrowdGroup(const FLinearColor& Colour);
	void AddCrowdInstance(float X, float Y, float Z, int32 Hash, float Yaw = 0.f);
	void AddGoal(float X, float Dir);
	void AddStands();
	void AddStadiumLighting();
	void AddAdBoards();
	void AddLighting();
};
