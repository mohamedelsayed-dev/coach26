#pragma once
#include "CoreMinimal.h"
#include "GameFramework/HUD.h"
#include "RLHUD.generated.h"

UCLASS()
class ARLHUD : public AHUD
{
	GENERATED_BODY()
public:
	virtual void DrawHUD() override;
};
