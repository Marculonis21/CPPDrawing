#ifndef _SHADER_HPP
#define _SHADER_HPP 

#include <iostream>
#include <fstream>
#include <sstream>
#include <string>
#include <utility>
 
#include <GL/glew.h>
#include <GLFW/glfw3.h>
#include <glm/glm.hpp>
#include <glm/gtc/type_ptr.hpp>
#include <vector>
 
// shared by Shader and Compute
class ShaderProgram
{
public:
    unsigned int program_ID;
    ~ShaderProgram();

    void use();

    void set_int(const std::string & name, int value) const;
    void set_float(const std::string & name, float value) const;
    void set_vec3(const std::string & name, glm::vec3 vec) const;
    void set_vec4(const std::string & name, glm::vec4 vec) const;
    void set_mat4(const std::string & name, glm::mat4 mat) const;

protected:
    void addShader(const char *shaderPath, GLenum shaderType);
    void linkProgram();

private:
    std::vector<GLuint> shaders;

    bool checkShaderCode(GLuint shader, const std::string & shaderPath);
    std::string readShaderFile(const char * file_path);
};

class Shader : public ShaderProgram
{
public:
    // list of {path, shader type}
    Shader(const std::vector<std::pair<const char *, GLenum>> & stages);
};

class Compute : public ShaderProgram
{
public:
    Compute(const char *compute_shader_path);

    void dispatch(GLuint workGroup_X, GLuint workGroup_Y, GLuint workGroup_Z);
    void wait();
};

#endif
