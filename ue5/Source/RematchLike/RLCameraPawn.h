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

	UPROPERTY(EditAnywhere, BlueprintReadWrite) float FollowDistance = 565.f;
	UPROPERTY(EditAnywhere, BlueprintReadWrite) float FollowHeight = 290.f;
	UPROPERTY(EditAnywhere, BlueprintReadWrite) float PitchDegrees = -11.f;
	UPROPERTY(EditAnywhere, BlueprintReadWrite) float FovDegrees = 85.f;
	UPROPERTY(EditAnywhere, BlueprintReadWrite) float YawOffsetDegrees = 6.6f;
	UPROPERTY(EditAnywhere, BlueprintReadWrite) float FollowSpeed = 0.9f;
};
