#pragma once

#include "CoreMinimal.h"
#include "Animation/AnimInstance.h"
#include "LocomotionAnimInstance.generated.h"

class UBlendSpace;

UCLASS()
class REMATCHLIKE_API ULocomotionAnimInstance : public UAnimInstance
{
	GENERATED_BODY()

public:
	virtual void NativeInitializeAnimation() override;
	virtual void NativeUpdateAnimation(float DeltaSeconds) override;

	UPROPERTY(BlueprintReadOnly, Category = "Locomotion")
	float Speed = 0.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Locomotion")
	TObjectPtr<UBlendSpace> Locomotion = nullptr;

private:
	UPROPERTY(Transient)
	TObjectPtr<APawn> CachedPawn = nullptr;
};
