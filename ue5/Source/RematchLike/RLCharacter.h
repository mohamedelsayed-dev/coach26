#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "Components/TextRenderComponent.h"
#include "RLCharacter.generated.h"

UCLASS()
class ARLCharacter : public ACharacter
{
	GENERATED_BODY()
public:
	ARLCharacter();
	virtual void Tick(float DeltaSeconds) override;
	virtual void BeginPlay() override;
	void ForceFaceVisible();

	UPROPERTY(EditAnywhere, BlueprintReadWrite) int32 Team = 0;
	UPROPERTY(EditAnywhere, BlueprintReadWrite) int32 ShirtNumber = 10;
	UPROPERTY(EditAnywhere, BlueprintReadWrite) FVector HomePosition = FVector::ZeroVector;
	UPROPERTY(BlueprintReadOnly) float Stamina = 1.f;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) USceneComponent* LegLPivot;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) USceneComponent* LegRPivot;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) USceneComponent* ArmLPivot;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) USceneComponent* ArmRPivot;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* TorsoMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* ShortsMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* LegLMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* LegRMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* SockLMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* SockRMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* BootLMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* BootRMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* ArmLMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* ArmRMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* HeadMesh;
	UPROPERTY() UStaticMeshComponent* FaceMesh = nullptr;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* HairMesh;
	UPROPERTY() TArray<UStaticMeshComponent*> HeadParts;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) USkeletalMeshComponent* SkeletalBody;
	UPROPERTY() UAnimSequence* AnimIdle = nullptr;
	UPROPERTY() UAnimSequence* AnimWalk = nullptr;
	UPROPERTY() UAnimSequence* AnimRun = nullptr;
	UPROPERTY() UAnimSequence* CurrentAnim = nullptr;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* ChestMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* HipsMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* NeckMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* ForearmLMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* ForearmRMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* HandLMesh;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UStaticMeshComponent* HandRMesh;


	void ApplyTeamColour();
	void AnimateMhBody(float DeltaSeconds, float Speed);
	void BuildKit();

	UPROPERTY() bool bMhBody = false;
	UPROPERTY() bool bSoldier = false;

private:
	TArray<FName> SwingBones;
	TArray<FRotator> SwingBase;
	int32 LastKitTeam = -1;
	UPROPERTY() TArray<UStaticMeshComponent*> KitParts;
	UPROPERTY() UTextRenderComponent* NumberText = nullptr;
	float MhPhase = 0.f;
	float StridePhase = 0.f;
	float KickCooldown = 0.f;
};
