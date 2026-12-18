#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Pawn.h"
#include "RLCameraPawn.generated.h"

class UCameraComponent;

UCLASS()
class ARLCameraPawn : public APawn
{
	GENERATED_BODY()
public:
	ARLCameraPawn();
	virtual void Tick(float DeltaSeconds) override;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) USceneComponent* Root;
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly) UCameraComponent* Camera;

	UPROPERTY(EditAnywhere, BlueprintReadWrite) float FollowDistance = 780.f;
	UPROPERTY(EditAnywhere, BlueprintReadWrite) float FollowHeight = 430.f;
	UPROPERTY(EditAnywhere, BlueprintReadWrite) float PitchDegrees = -17.f;
	UPROPERTY(EditAnywhere, BlueprintReadWrite) float FovDegrees = 72.f;
	UPROPERTY(EditAnywhere, BlueprintReadWrite) float YawOffsetDegrees = 6.6f;
	UPROPERTY(EditAnywhere, BlueprintReadWrite) float FollowSpeed = 0.9f;
};
