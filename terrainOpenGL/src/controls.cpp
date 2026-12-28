#include <iostream>

// Include GLFW
#include <GLFW/glfw3.h>

// Include GLM
#include <glm/glm.hpp>
#include <glm/gtc/matrix_transform.hpp>
using namespace glm;

#include "controls.hpp"

glm::mat4 ViewMatrix;
glm::mat4 ProjectionMatrix;

glm::mat4 getViewMatrix(){
	return ViewMatrix;
}
glm::mat4 getProjectionMatrix(){
	return ProjectionMatrix;
}


struct CameraView {
	glm::vec3 position;
	float horizontalAngle;
	float verticalAngle;
};

int viewIndex = 0;
const CameraView savedViews[] = {
	{glm::vec3(-3, 7, 8), 2.0, -0.8},
	{glm::vec3(4.24276, 1.85056, 1.6566), 1.02, -0.42}
};

glm::vec3 position = savedViews[viewIndex].position;
float horizontalAngle = savedViews[viewIndex].horizontalAngle;
float verticalAngle = savedViews[viewIndex].verticalAngle;
// Initial Field of View
float fov = 45.0f;

const float base_speed = 1.0f; // 3 units / second
const float mouseSpeed = 0.005f;
float speed;


void computeMatricesFromInputs(GLFWwindow* window, int screen_width, int screen_height){

	// glfwGetTime is called only once, the first time this function is called
	static double lastTime = glfwGetTime();

	// Compute time difference between current and last frame
	double currentTime = glfwGetTime();
	float deltaTime = float(currentTime - lastTime);

	// Get mouse position
	double xpos, ypos;
	glfwGetCursorPos(window, &xpos, &ypos);

	// Reset mouse position for next frame
	glfwSetCursorPos(window, screen_width/2, screen_height/2);

	// Compute new orientation
	horizontalAngle += mouseSpeed * float(screen_width/2 - xpos );
	verticalAngle   += mouseSpeed * float(screen_height/2 - ypos );

	static bool pPressed = false, lPressed = false;

	bool p = glfwGetKey( window, GLFW_KEY_P ) == GLFW_PRESS;
	if (p && !pPressed){
		std::cout << "{glm::vec3(" << position.x << ", " << position.y << ", " << position.z << "), "
		          << horizontalAngle << ", " << verticalAngle << "}," << std::endl;
	}
	pPressed = p;

	bool l = glfwGetKey( window, GLFW_KEY_L ) == GLFW_PRESS;
	if (l && !lPressed){
		viewIndex = (viewIndex + 1) % (sizeof(savedViews) / sizeof(savedViews[0]));
		position = savedViews[viewIndex].position;
		horizontalAngle = savedViews[viewIndex].horizontalAngle;
		verticalAngle = savedViews[viewIndex].verticalAngle;
	}
	lPressed = l;

	// Direction : Spherical coordinates to Cartesian coordinates conversion
	glm::vec3 direction(
		cos(verticalAngle) * sin(horizontalAngle), 
		sin(verticalAngle),
		cos(verticalAngle) * cos(horizontalAngle)
	);
	
	// Right vector
	glm::vec3 right = glm::vec3(
		sin(horizontalAngle - 3.14f/2.0f), 
		0,
		cos(horizontalAngle - 3.14f/2.0f)
	);
	
	// Up vector
	glm::vec3 up = glm::cross( right, direction );

	speed = base_speed;
	if (glfwGetKey( window, GLFW_KEY_LEFT_SHIFT ) == GLFW_PRESS){
		speed = base_speed * 4;
	}

	if (glfwGetKey( window, GLFW_KEY_LEFT_CONTROL ) == GLFW_PRESS){
		speed = base_speed * 0.25;
	}

	// Move forward
	if (glfwGetKey( window, GLFW_KEY_W ) == GLFW_PRESS){
		position += direction * deltaTime * speed;
	}
	// Move backward
	if (glfwGetKey( window, GLFW_KEY_S ) == GLFW_PRESS){
		position -= direction * deltaTime * speed;
	}
	// Strafe right
	if (glfwGetKey( window, GLFW_KEY_D ) == GLFW_PRESS){
		position += right * deltaTime * speed;
	}
	// Strafe left
	if (glfwGetKey( window, GLFW_KEY_A ) == GLFW_PRESS){
		position -= right * deltaTime * speed;
	}

	// UP/DOWN
	if (glfwGetKey( window, GLFW_KEY_E ) == GLFW_PRESS){
		position += up * deltaTime * speed;
	}
	if (glfwGetKey( window, GLFW_KEY_Q ) == GLFW_PRESS){
		position -= up * deltaTime * speed;
	}

	// Projection matrix : 45 Field of View, 4:3 ratio, display range : 0.1 unit <-> 100 units
	ProjectionMatrix = glm::perspective(glm::radians(fov), float(screen_width) / float(screen_height), 0.01f, 100.0f);
	// Camera matrix
	ViewMatrix       = glm::lookAt(
								position,           // Camera is here
								position+direction, // and looks here : at the same position, plus "direction"
								up                  // Head is up (set to 0,-1,0 to look upside-down)
						   );

	// For the next frame, the "last time" will be "now"
	lastTime = currentTime;
}
