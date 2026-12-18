#pragma once

#include "CoreMinimal.h"
#include "RLCharacter.h"
#include "RLBroadcastCharacter.generated.h"

class ARLBall;
class UCameraComponent;
class USpringArmComponent;

UCLASS()
class ARLBroadcastCharacter : public ARLCharacter
{
	GENERATED_BODY()

public:
	ARLBroadcastCharacter();

	virtual void Tick(float DeltaSeconds) override;
	virtual void BeginPlay() override;

protected:
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Camera")
	TObjectPtr<USpringArmComponent> CameraBoom;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Camera")
	TObjectPtr<UCameraComponent> FollowCamera;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Camera")
	float DesiredArmLength = 500.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Camera")
	float ArmLengthInterpSpeed = 5.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Camera")
	float RotationInterpSpeed = 4.5f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Camera")
	float FollowPitch = -12.0f;

private:
	TWeakObjectPtr<ARLBall> TrackedBall;
	float BallSearchCountdown = 0.0f;

	void FindTrackedBall();
};
